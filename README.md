# Shinobi Rice

[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE)
![Platform](https://img.shields.io/badge/Platform-Arch%20Linux-1793D1.svg)
![WM](https://img.shields.io/badge/WM-Hyprland-58E1FF.svg)

An anime-inspired red-team desktop for Hyprland and Quickshell, built on top of
end-4's *illogical-impulse*. Use your own pictures, colours and apps.

Boot and login screens live in the companion project, **Shinobi Splash**.

## What you get
| Script | Feature | Shortcut |
|---|---|---|
| `shinobi_launchers.sh` | Desktop launcher panel and a macOS-like dock | `Ctrl+Alt+Space` (panel) |
| `shinobi_bar.py` | Side bar: avatar, volume and brightness sliders, music card, power button | |
| `shinobi_topbar.sh` | The same layout for the top bar | |
| `shinobi_ops.sh` | Desktop Ops card (target, VPN IP, to-do) and cava visualizer | |
| `shinobi_ctf.sh` | CTF mode (workspace folders and notes) and annotated screenshots | `Ctrl+Alt+C`, `Super+Shift+S` |
| `shinobi_themes.sh` | Theme switcher: wallpaper, accent and bar position | `Ctrl+Alt+W` |
| `shinobi_startup.sh` | Opens your apps on chosen workspaces at login | |
| `shinobi_set.sh` | Puts your own pictures in place | |

## Requirements
- Hyprland 0.57+ with the Lua config (`~/.config/hypr/custom/*.lua`)
- Quickshell, with end-4 illogical-impulse copied to `~/.config/quickshell/shinobi`
- `jq grim slurp wl-clipboard cava`, plus `swappy` or `satty`
- `imagemagick` if your pictures are not already in the right format

## Install
Back up first: `cp -r ~/.config ~/config.backup`

```bash
git clone <this-repository-url> Shinobi_Rice && cd Shinobi_Rice

# 1. your pictures (none are included)
bash scripts/shinobi_set.sh wallpaper ~/path/to/wallpaper.jpg
bash scripts/shinobi_set.sh avatar    ~/path/to/you.jpg
bash scripts/shinobi_set.sh music     ~/path/to/cover.jpg

# 2. the features you want
bash scripts/shinobi_launchers.sh
python3 scripts/shinobi_bar.py
bash scripts/shinobi_topbar.sh
bash scripts/shinobi_ops.sh
bash scripts/shinobi_ctf.sh
bash scripts/shinobi_themes.sh
bash scripts/shinobi_startup.sh
```

## Make it yours
**Terminal picture**
```bash
bash scripts/shinobi_set.sh terminal ~/path/to/you.png
```
It prints the `fastfetch` line to add to your shell config (needs a sixel-capable terminal such as foot).

**Dock and panel apps** - edit `~/.config/shinobi/dock.json` and `panel.json`.
In the dock, `app` is a regular expression for the window class, so a running window
stays on its pinned icon.

**New theme** (name, wallpaper, accent colour, bar position)
```bash
bash scripts/shinobi_set.sh theme crimson ~/path/to/wall.jpg ff4d5e top
```
Each theme is a folder in `~/Pictures/themes/<name>/` with `wallpaper.jpg`,
`avatar.jpg`, `music.jpg` and `theme.json`.

**Startup apps** - edit `~/.config/shinobi/startup.conf`:
```
# workspace | window class (regex) | command
1 | ^firefox$ | firefox
2 | ^foot$    | foot
```
Find a window's class with `hyprctl clients | grep class`.

## Project layout
```
scripts/      one installer per feature
quickshell/   launcher panel and dock
```

## Troubleshooting
- **A widget does not show:** run `qs -c ops` (or `shinobi`) in a terminal and read the error.
- **A running app shows twice in the dock:** put its class (`hyprctl clients | grep class`) in `dock.json`.
- **A startup app lands on the wrong workspace:** check its class and fix the regex in `startup.conf`.
- **"Could not find ... block":** your illogical-impulse version differs; nothing was changed.
- **Turn CTF mode off:** `~/.local/bin/shinobi-ctf off`

## Credits and license
The bar patches build on [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland). Licensed under GPL-3.0.
No anime artwork or wallpapers are distributed here.


---
Contributions and suggestions are welcome. ⭐
