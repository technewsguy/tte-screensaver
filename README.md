<p align="center"><img src="assets/logo.png" width="128" alt="TTE Screensaver logo"></p>

# TTE Screensaver

An animated text screensaver for the KDE Plasma 6 desktop, made for **SteamOS Desktop Mode**.
When your desktop has been idle for a while, it opens fullscreen and plays random
[terminaltexteffects](https://github.com/ChrisBuilds/terminaltexteffects) animations on a big
ASCII-art word ("SteamOS" by default). Move the mouse or press a key to close it.

Inspired by the [Omarchy](https://omarchy.org/screensaver/) screensaver: same effects, same
text size, and the same way of picking effects.

**Get it from the [KDE Store](https://www.opendesktop.org/p/2383868/)**, or install it from
source (see [Install](#install)).

![The fireworks effect forming the banner](assets/gallery/1-fireworks.png)

> Not affiliated with or endorsed by Valve. "SteamOS" is only the default banner text.

## Features

- **System tray widget**: turn it on or off, preview it, see recently played effects, and
  click one to play it.
- **Settings window**: idle time, banner text and font, which of the 37 effects to use, and
  whether to skip starting while SteamVR is running.
- **Picks effects evenly**: never repeats the last effect, and effects that have played less
  often are more likely to come next.
- **Respects idle blockers**: won't start while a video or game is blocking sleep, or while
  the screen is locked.
- **Survives SteamOS updates**: everything installs into your home folder, and the root
  filesystem is never touched.

## Requirements

- KDE Plasma 6 in a **Wayland** session (SteamOS Desktop Mode qualifies; X11 isn't supported)
- Konsole
- Python 3 with `venv`, plus internet access the first time (to install `terminaltexteffects`
  and `pyfiglet`)

Game Mode isn't supported, and it's tested on a single monitor.

## Install

### From Plasma (KDE Store)

Store page: https://www.opendesktop.org/p/2383868/

1. Right-click the desktop or panel → **Add or Manage Widgets** → **Get New** →
   **Download New Plasma Widgets**.
2. Search for **TTE Screensaver** and click **Install**.
3. Open the system tray's ⌃ arrow → **Configure System Tray** → **Entries**, and set
   **TTE Screensaver** to *Always shown*. (Or log out and back in, and it will appear by itself.)

When the widget first loads, it sets up the rest by itself: the idle service, the scripts,
and a private Python environment with `terminaltexteffects`. This needs internet once and
takes up to a minute; the popup shows progress, or the error with a **Retry** button.

### From source

```sh
git clone https://github.com/technewsguy/tte-screensaver.git
cd tte-screensaver
./install.sh
systemctl --user restart plasma-plasmashell.service   # shows the tray icon
```

To try it right away, run `tte-screensaver` or click **Preview** in the tray popup.

## Usage

Click the tray icon:

- **Start when idle**: the on/off switch.
- **Preview**: starts the screensaver after a short pause.
- **Settings…**: idle time, banner text and font, effects, SteamVR option.
- **Recently played**: click an effect to play it.

From a terminal:

| What | Command |
|---|---|
| Start it now | `tte-screensaver` |
| Start with a given effect | `tte-screensaver fireworks` |
| Turn off | `systemctl --user disable --now tte-screensaver-idle` |
| Turn on | `systemctl --user enable --now tte-screensaver-idle` |
| Watch the idle log | `journalctl --user -u tte-screensaver-idle -f` |

Settings live in `~/.config/tte-screensaver/`. The widget rewrites them, so use its
Settings window rather than editing them by hand.

## How it works

Everything ships inside the widget package (`widget/`), so the KDE Store version and the
source version are the same.

| Part | What it does |
|---|---|
| `widget/contents/ui/` | The system tray widget and its settings page (QML, no compiling needed). |
| `widget/contents/code/setup.sh` | Run by the widget each time it loads. Installs or updates the parts below into `$HOME` when the widget's version changes; otherwise does nothing. |
| `idle-watcher.py` | User service (`tte-screensaver-idle`) that asks KWin to report idle time over the Wayland `ext_idle_notifier_v1` protocol (pure Python, no extra packages), then starts the screensaver. |
| `tte-screensaver` | Opens a fullscreen, black Konsole window with its own profile (18 px Hack font). |
| `tte-screensaver-run` | Runs inside that window: picks an effect, plays it with `tte`, and repeats; exits on any key, mouse movement or focus change. |

`tte` and `pyfiglet` live in their own Python environment in
`~/.local/share/tte-screensaver/venv`. If a SteamOS update changes the system Python
version, the launcher rebuilds it automatically (this needs internet).

**Note:** the `matrix` effect runs for about 3 minutes at full-screen size, because `tte`
calculates every character in Python. You can untick it in Settings.

## Uninstall

Uninstalling the widget (from **Get New Widgets** or `kpackagetool6`) is enough: within
about 30 seconds, the idle service notices and removes the rest. Your settings and history
in `~/.config/tte-screensaver` and `~/.local/state/tte-screensaver` are kept.

From source:

```sh
./uninstall.sh          # keeps your settings
./uninstall.sh --purge  # also removes settings and history
```

## Building the store package

```sh
./build-plasmoid.sh     # writes dist/tte-screensaver-<version>.plasmoid
```

The version comes from `widget/metadata.json`. Bump it for every release, so installed
copies know to update their background parts.

## Credits

- [terminaltexteffects](https://github.com/ChrisBuilds/terminaltexteffects) by ChrisBuilds:
  all of the animation (MIT)
- [pyfiglet](https://github.com/pwaller/pyfiglet): draws the banner text (MIT)
- [Omarchy](https://omarchy.org): the idea, look and effect-picking approach

## License

MIT, see [LICENSE](LICENSE).
