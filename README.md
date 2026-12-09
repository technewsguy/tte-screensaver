# TTE Screensaver

An animated text screensaver for the KDE Plasma 6 desktop, made for **SteamOS Desktop Mode**.
When your desktop has been idle for a while, it opens fullscreen and plays random
[terminaltexteffects](https://github.com/ChrisBuilds/terminaltexteffects) animations on a big
ASCII-art word ("SteamOS" by default). Move the mouse or press a key to close it.

Inspired by the [Omarchy](https://omarchy.org/screensaver/) screensaver: same effects, same
text size, and the same way of picking effects.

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

```sh
git clone https://github.com/technewsguy/tte-screensaver.git
cd tte-screensaver
./install.sh
```

Then restart Plasma so the tray icon appears:

```sh
systemctl --user restart plasma-plasmashell.service
```

If the icon is hidden, open the tray's ⌃ arrow → **Configure System Tray** → **Entries**,
and set **TTE Screensaver** to *Always shown*.

To try it right away, run `steamos-screensaver` or click **Preview** in the tray popup.

## Usage

Click the tray icon:

- **Start when idle**: the on/off switch.
- **Preview**: starts the screensaver after a short pause.
- **Settings…**: idle time, banner text and font, effects, SteamVR option.
- **Recently played**: click an effect to play it.

From a terminal:

| What | Command |
|---|---|
| Start it now | `steamos-screensaver` |
| Start with a given effect | `steamos-screensaver fireworks` |
| Turn off | `systemctl --user disable --now steamos-screensaver-idle` |
| Turn on | `systemctl --user enable --now steamos-screensaver-idle` |
| Watch the idle log | `journalctl --user -u steamos-screensaver-idle -f` |

Settings live in `~/.config/steamos-screensaver/`. The widget rewrites them, so use its
Settings window rather than editing them by hand.

## How it works

| Part | What it does |
|---|---|
| `idle-watcher.py` | User service that asks KWin to report idle time over the Wayland `ext_idle_notifier_v1` protocol (pure Python, no extra packages), then starts the screensaver. |
| `steamos-screensaver` | Opens a fullscreen, black Konsole window with its own profile (18 px Hack font). |
| `steamos-screensaver-run` | Runs inside that window: picks an effect, plays it with `tte`, and repeats; exits on any key, mouse movement or focus change. |
| `widget/` | The Plasma system tray widget (QML, no compiling needed). |

`tte` and `pyfiglet` live in their own Python environment in
`~/.local/share/steamos-screensaver/venv`. If a SteamOS update changes the system Python
version, the launcher rebuilds it automatically (this needs internet).

**Note:** the `matrix` effect runs for about 3 minutes at full-screen size, because `tte`
calculates every character in Python. You can untick it in Settings.

## Uninstall

```sh
./uninstall.sh          # keeps your settings
./uninstall.sh --purge  # also removes settings and history
```

## Credits

- [terminaltexteffects](https://github.com/ChrisBuilds/terminaltexteffects) by ChrisBuilds:
  all of the animation (MIT)
- [pyfiglet](https://github.com/pwaller/pyfiglet): draws the banner text (MIT)
- [Omarchy](https://omarchy.org): the idea, look and effect-picking approach

## License

MIT, see [LICENSE](LICENSE).
