#!/usr/bin/env bash
# Desktop launcher panel (Ctrl+Alt+Space) and a macOS-like dock.
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
conf="$HOME/.config/shinobi"
mkdir -p "$conf" "$HOME/.config/hypr/custom"

for c in panel dock; do
    d="$HOME/.config/quickshell/$c"
    mkdir -p "$d"
    [ ! -f "$d/shell.qml" ] || [ -f "$d/shell.qml.bak" ] || cp "$d/shell.qml" "$d/shell.qml.bak"
    cp "$here/quickshell/$c/shell.qml" "$d/shell.qml"
done

# app lists: written once, then yours to edit
[ -f "$conf/panel.json" ] || cat > "$conf/panel.json" <<'JSON'
[
  { "name": "Brave",    "cmd": "brave",    "icon": "brave-desktop" },
  { "name": "Terminal", "cmd": "foot",     "icon": "foot" },
  { "name": "Files",    "cmd": "dolphin",  "icon": "system-file-manager" },
  { "name": "Chrome",   "cmd": "google-chrome-stable", "icon": "google-chrome" },
  { "name": "Obsidian", "cmd": "obsidian", "icon": "obsidian" },
  { "name": "WhatsApp", "cmd": "brave --app=https://web.whatsapp.com", "icon": "whatsapp" }
]
JSON
[ -f "$conf/dock.json" ] || cat > "$conf/dock.json" <<'JSON'
[
  { "name": "Files",      "cmd": "dolphin",  "icon": "system-file-manager", "app": "org\\.kde\\.dolphin" },
  { "name": "Terminal",   "cmd": "foot",     "icon": "foot",          "app": "foot" },
  { "name": "Brave",      "cmd": "brave",    "icon": "brave-desktop", "app": "brave-browser" },
  { "name": "Chrome",     "cmd": "google-chrome-stable", "icon": "google-chrome", "app": "google-chrome" },
  { "name": "Obsidian",   "cmd": "obsidian", "icon": "obsidian",      "app": "obsidian|md\\.obsidian\\.Obsidian|electron" },
  { "name": "WhatsApp",   "cmd": "brave --app=https://web.whatsapp.com", "icon": "whatsapp", "app": "(brave|chrome)-web\\.whatsapp\\.com__.*" },
  { "name": "Wireshark",  "cmd": "wireshark", "icon": "org.wireshark.Wireshark", "app": "org\\.wireshark\\.Wireshark" },
  { "name": "Discord",    "cmd": "vesktop",  "icon": "discord",       "app": "vesktop|discord" },
  { "name": "Spotify",    "cmd": "spotify-launcher", "icon": "spotify-launcher", "app": "spotify" },
  { "name": "Burp Suite", "cmd": "burpsuite", "icon": "burpsuite",    "app": "burp-StartBurp" }
]
JSON

f="$HOME/.config/hypr/custom/keybinds.lua"
touch "$f"
grep -q 'qs -c panel ipc' "$f" || cat >> "$f" <<'LUA'

hl.bind("CTRL + ALT + Space", hl.dsp.exec_cmd("qs -c panel ipc call panel toggle || qs -c panel -d"))
LUA
f="$HOME/.config/hypr/custom/execs.lua"
touch "$f"
for c in panel dock; do
    grep -q "qs -c $c -d" "$f" || printf '\nhl.on("hyprland.start", function() hl.exec_cmd("qs -c %s -d") end)\n' "$c" >> "$f"
    qs kill -c $c >/dev/null 2>&1 || true
    qs -c $c -d || true
done
echo "Done. Edit the app lists in $conf"
