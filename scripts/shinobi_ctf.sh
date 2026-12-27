#!/usr/bin/env bash
# CTF mode (CTRL+ALT+C) and annotated screenshots (SUPER+SHIFT+S)
set -e
bin="$HOME/.local/bin"
q="$HOME/.config/quickshell/ctf"
mkdir -p "$bin" "$q" "$HOME/.config/satty" "$HOME/.local/state"

cat > "$bin/shinobi-shot" <<'SHOT'
#!/usr/bin/env bash
area=$(slurp) || exit 0
ctf=$(cat "$HOME/.local/state/shinobi-ctf" 2>/dev/null)
if [ -n "$ctf" ] && [ -d "$ctf" ]; then dir="$ctf/screenshots"; else dir="$HOME/Pictures/Screenshots"; fi
mkdir -p "$dir"
out="$dir/$(date +%F_%H-%M-%S).png"
# swappy opens faster on some GPUs; satty is used when swappy is not installed
if command -v swappy >/dev/null; then
    grim -g "$area" - | swappy -f - -o "$out"
else
    grim -g "$area" -t ppm - | satty --filename - --output-filename "$out" \
        --copy-command wl-copy --initial-tool rectangle
fi
SHOT

cat > "$bin/shinobi-ctf" <<'CTF'
#!/usr/bin/env bash
# usage: shinobi-ctf <name> [ip]      (shinobi-ctf off = turn CTF mode off)
state="$HOME/.local/state"
if [ "$1" = "off" ] || [ -z "$1" ]; then rm -f "$state/shinobi-ctf"; exit 0; fi
name=${1//[^A-Za-z0-9._-]/-}
name=${name#"${name%%[!.-]*}"}
[ -n "$name" ] || exit 1
ip=$2
[[ "$ip" =~ ^[A-Za-z0-9.:-]*$ ]] || ip=""

dir="$HOME/ctf/$name"
mkdir -p "$dir/scans" "$dir/loot" "$dir/screenshots"
[ -f "$dir/notes.md" ] || printf '# %s\n\nTarget: %s\nDate: %s\n\n## Recon\n\n## Exploit\n\n## Flags\n' "$name" "$ip" "$(date +%F)" > "$dir/notes.md"
echo "$dir" > "$state/shinobi-ctf"

# put the target into the Ops card
if [ -n "$ip" ]; then
    f="$state/shinobi-ops.json"
    [ -s "$f" ] || echo '{}' > "$f"
    qs kill -c ops
    jq --arg ip "$ip" '.target=$ip' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    qs -c ops -d
fi

editor=nano
for e in nvim vim nano micro; do command -v "$e" >/dev/null && { editor=$e; break; }; done

open_on() { hyprctl dispatch "hl.dsp.exec_cmd(\"$2\", { workspace = \"$1 silent\" })"; }
open_on 2 "foot -D $dir"
open_on 5 "burpsuite"
open_on 7 "foot -D $dir -e $editor notes.md"
hyprctl dispatch 'hl.dsp.focus({ workspace = "2" })'
CTF
chmod +x "$bin/shinobi-shot" "$bin/shinobi-ctf"

cat > "$q/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "#aa0f0a0d"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        function start() {
            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/shinobi-ctf",
                nameInput.text.trim() || "off", ipInput.text.trim()])
            Qt.quit()
        }

        component Box: Rectangle {
            width: 320; height: 40; radius: 10; color: "#2a1b21"
        }

        Rectangle {
            anchors.centerIn: parent
            width: 360
            height: col.implicitHeight + 40
            radius: 18
            color: "#1a1115"
            border.color: "#ff9a3c"

            Column {
                id: col
                anchors.centerIn: parent
                spacing: 12

                Text { text: "忍  CTF MODE"; color: "#ff9a3c"; font.pixelSize: 18; font.bold: true }
                Box {
                    TextInput {
                        id: nameInput
                        anchors { fill: parent; margins: 10 }
                        color: "#f3dde1"
                        font.pixelSize: 15
                        focus: true
                        KeyNavigation.tab: ipInput
                        Keys.onEscapePressed: Qt.quit()
                        onAccepted: ipInput.forceActiveFocus()
                        Text { visible: !nameInput.text; text: "Machine name"; color: "#66f3dde1"; font.pixelSize: 15 }
                    }
                }
                Box {
                    TextInput {
                        id: ipInput
                        anchors { fill: parent; margins: 10 }
                        color: "#f3dde1"
                        font.pixelSize: 15
                        KeyNavigation.tab: nameInput
                        Keys.onEscapePressed: Qt.quit()
                        onAccepted: win.start()
                        Text { visible: !ipInput.text; text: "Target IP"; color: "#66f3dde1"; font.pixelSize: 15 }
                    }
                }
                Text { text: "Enter: start  ·  Esc: close  ·  empty name: CTF mode off"; color: "#88f3dde1"; font.pixelSize: 11 }
            }
        }
    }
}
QML

[ -f "$HOME/.config/satty/config.toml" ] || cat > "$HOME/.config/satty/config.toml" <<'SATTY'
[general]
actions-on-enter = ["save-to-clipboard", "save-to-file", "exit"]
actions-on-escape = ["exit"]
SATTY

f="$HOME/.config/hypr/custom/keybinds.lua"
touch "$f"
grep -q 'shinobi-shot' "$f" || cat >> "$f" <<'LUA'

hl.bind("CTRL + ALT + C", hl.dsp.exec_cmd("qs -c ctf -n"))
hl.unbind("SUPER + SHIFT + S")
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/shinobi-shot"))
LUA
echo "Done."
