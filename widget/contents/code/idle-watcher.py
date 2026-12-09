#!/usr/bin/env python3
"""Launch the screensaver when the KDE Wayland session goes idle.

Talks the Wayland wire protocol directly (stdlib only) and uses
ext_idle_notifier_v1.get_idle_notification, which respects idle inhibitors
(video players, games), so it won't fire while something is playing.
"""
import os
import socket
import struct
import subprocess
import sys
import time

CONFIG = os.path.expanduser("~/.config/tte-screensaver/config")
WIDGET_ID = "io.github.technewsguy.tte-screensaver"
UNINSTALL = os.path.expanduser("~/.local/share/tte-screensaver/uninstall.sh")


def widget_installed():
    data_dirs = [os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")]
    data_dirs += (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
    return any(os.path.isdir(os.path.join(d, "plasma", "plasmoids", WIDGET_ID)) for d in data_dirs if d)


def clean_up_if_widget_removed():
    """The widget installs this service; if the widget is uninstalled, remove the rest too."""
    if widget_installed():
        return False
    time.sleep(30)  # an update replaces the widget folder: make sure it's really gone
    if widget_installed() or not os.path.exists(UNINSTALL):
        return False
    print("widget was uninstalled; removing the screensaver", flush=True)
    # Run outside this service: the uninstaller stops it, which would kill a child process.
    subprocess.run(["systemd-run", "--user", "--collect", "bash", UNINSTALL])
    return True


def load_config():
    conf = {"IDLE_TIMEOUT": "150", "SKIP_STEAMVR": "true"}  # 150 s is Omarchy's default
    try:
        with open(CONFIG) as f:
            for line in f:
                key, sep, val = line.partition("=")
                if sep and not key.lstrip().startswith("#"):
                    conf[key.strip()] = val.strip().strip('"')
    except OSError:
        pass
    return conf


def load_timeout():
    try:
        return max(10, int(load_config()["IDLE_TIMEOUT"]))
    except ValueError:
        return 150


class Wayland:
    def __init__(self):
        name = os.environ.get("WAYLAND_DISPLAY", "wayland-0")
        path = name if name.startswith("/") else os.path.join(os.environ["XDG_RUNTIME_DIR"], name)
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.connect(path)
        self.next_id = 2  # 1 is wl_display
        self.buf = b""

    def new_id(self):
        i = self.next_id
        self.next_id += 1
        return i

    @staticmethod
    def string(s):
        b = s.encode() + b"\0"
        return struct.pack("=I", len(b)) + b + b"\0" * (-len(b) % 4)

    def send(self, obj, opcode, payload=b""):
        size = 8 + len(payload)
        self.sock.sendall(struct.pack("=II", obj, (size << 16) | opcode) + payload)

    def events(self):
        while True:
            while len(self.buf) >= 8:
                obj, word = struct.unpack_from("=II", self.buf)
                size, opcode = word >> 16, word & 0xFFFF
                if len(self.buf) < size:
                    break
                payload, self.buf = self.buf[8:size], self.buf[size:]
                yield obj, opcode, payload
            data = self.sock.recv(4096)
            if not data:
                raise ConnectionError("compositor closed the connection")
            self.buf += data


def parse_global(p):
    name, slen = struct.unpack_from("=II", p)
    iface = p[8:8 + slen - 1].decode()
    off = 8 + slen + (-slen % 4)
    (version,) = struct.unpack_from("=I", p, off)
    return name, iface, version


def should_skip():
    # SteamVR: head movement isn't desktop input, so the desktop looks idle mid-game.
    skip_vr = load_config().get("SKIP_STEAMVR", "true") != "false"
    if skip_vr and subprocess.run(["pgrep", "-x", "vrcompositor"], capture_output=True).returncode == 0:
        return "SteamVR running"
    if subprocess.run(["pgrep", "-f", "tte-screensaver-run"], capture_output=True).returncode == 0:
        return "already running"
    locked = subprocess.run(
        ["qdbus6", "org.freedesktop.ScreenSaver", "/ScreenSaver", "org.freedesktop.ScreenSaver.GetActive"],
        capture_output=True, text=True).stdout.strip()
    if locked == "true":
        return "screen locked"
    return None


def main():
    if "KDE" not in os.environ.get("XDG_CURRENT_DESKTOP", ""):
        print("not a KDE session; exiting", flush=True)
        return 0
    if clean_up_if_widget_removed():
        return 0
    timeout = load_timeout()
    wl = Wayland()
    registry, sync_cb = wl.new_id(), wl.new_id()
    wl.send(1, 1, struct.pack("=I", registry))  # wl_display.get_registry
    wl.send(1, 0, struct.pack("=I", sync_cb))   # wl_display.sync

    globals_ = {}
    events = wl.events()
    for obj, op, p in events:
        if obj == registry and op == 0:
            name, iface, version = parse_global(p)
            globals_.setdefault(iface, (name, version))
        elif obj == sync_cb:
            break
        elif obj == 1 and op == 0:
            sys.exit(f"wayland error: {p!r}")

    def bind(iface, version):
        name, _ = globals_[iface]
        oid = wl.new_id()
        wl.send(registry, 0, struct.pack("=I", name) + wl.string(iface) + struct.pack("=II", version, oid))
        return oid

    if "ext_idle_notifier_v1" not in globals_:
        sys.exit("compositor lacks ext_idle_notifier_v1")
    seat = bind("wl_seat", 1)
    notifier = bind("ext_idle_notifier_v1", 1)
    notification = wl.new_id()
    wl.send(notifier, 1, struct.pack("=III", notification, timeout * 1000, seat))
    print(f"watching for {timeout}s idle", flush=True)

    for obj, op, p in events:
        if obj == 1 and op == 0:
            sys.exit(f"wayland error: {p!r}")
        if obj != notification:
            continue
        if op == 0:  # idled
            if clean_up_if_widget_removed():
                return 0
            reason = should_skip()
            if reason:
                print(f"idle, skipped: {reason}", flush=True)
            else:
                print(f"idle at {time.strftime('%H:%M:%S')}, launching", flush=True)
                subprocess.Popen(["tte-screensaver"], start_new_session=True)
        elif op == 1:  # resumed
            print("resumed", flush=True)


if __name__ == "__main__":
    sys.exit(main())
