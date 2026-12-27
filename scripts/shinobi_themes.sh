#!/usr/bin/env bash
# Shinobi theme switcher v2: CTRL+ALT+W, each theme = a folder in ~/Pictures/themes
set -e
d="$HOME/.config/quickshell/themes"
t="$HOME/Pictures/themes"
mkdir -p "$d" "$t" "$HOME/.local/state"

# save the current look as the "shinobi" theme (only the first time)
if [ ! -d "$t/shinobi" ]; then
    mkdir -p "$t/shinobi"
    cp "$HOME/Pictures/shinobi.jpg" "$t/shinobi/wallpaper.jpg"
    cp "$HOME/Pictures/avatar.jpg" "$t/shinobi/avatar.jpg"
    cp "$HOME/Pictures/music.jpg" "$t/shinobi/music.jpg"
    printf '{ "bar": "side", "accent": "ff9a3c" }\n' > "$t/shinobi/theme.json"
fi


cat > "$d/apply.sh" <<'APPLY'
#!/usr/bin/env bash
# usage: apply.sh <theme folder>
th="$1"
cfg="$HOME/.config/illogical-impulse/config.json"
state="$HOME/.local/state/shinobi-accent"
[ -f "$th/wallpaper.jpg" ] || exit 1

# images: panel header, side bar top, music card
cp "$th/wallpaper.jpg" "$HOME/Pictures/shinobi.jpg"
[ -f "$th/avatar.jpg" ] && cp "$th/avatar.jpg" "$HOME/Pictures/avatar.jpg"
[ -f "$th/music.jpg" ] && cp "$th/music.jpg" "$HOME/Pictures/music.jpg"

# accent colour in our own widgets
old=$(cat "$state" 2>/dev/null || echo ff9a3c)
new=$(jq -r '.accent // "ff9a3c"' "$th/theme.json" 2>/dev/null || echo ff9a3c)
if [[ "$new" =~ ^[0-9a-fA-F]{6}$ && "$old" != "$new" ]]; then
    q="$HOME/.config/quickshell"
    for f in "$q"/panel/*.qml "$q"/dock/*.qml "$q"/ops/*.qml \
             "$q"/shinobi/modules/ii/verticalBar/Bar*.qml \
             "$q"/shinobi/modules/ii/overview/OverviewWidget.qml; do
        [ -f "$f" ] && sed -i -E "s/#([0-9a-fA-F]{2})?$old\b/#\1$new/g" "$f"
    done
    echo "$new" > "$state"
fi

# bar position: side (left) or top
pos=$(jq -r '.bar // "side"' "$th/theme.json" 2>/dev/null || echo side)
vertical=true; [ "$pos" = "top" ] && vertical=false
qs kill -c shinobi
cp "$cfg" "$cfg.pre-theme"
jq --argjson v "$vertical" '.bar.vertical=$v | .bar.bottom=false' "$cfg.pre-theme" > "$cfg"
qs -c shinobi -d
sleep 2
"$HOME/.config/quickshell/shinobi/scripts/colors/switchwall.sh" --image "$th/wallpaper.jpg" --mode dark
for c in panel dock ops; do qs kill -c $c; qs -c $c -d; done
APPLY
chmod +x "$d/apply.sh"

cat > "$d/shell.qml" <<'QML'
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "#cc0f0a0d"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        function apply(path) {
            Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/themes/apply.sh", path])
            Qt.quit()
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Qt.quit()
            MouseArea { anchors.fill: parent; onClicked: Qt.quit() }

            Text {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 90 }
                text: "忍  THEMES   ·   Esc to close"
                color: "#ff9a3c"
                font.pixelSize: 24
            }

            GridView {
                anchors.centerIn: parent
                width: Math.min(4, Math.max(1, count)) * cellWidth
                height: parent.height - 260
                cellWidth: 340
                cellHeight: 220
                clip: true
                model: FolderListModel {
                    folder: "file://" + Quickshell.env("HOME") + "/Pictures/themes"
                    showFiles: false
                    showDotAndDotDot: false
                }
                delegate: Item {
                    id: cell
                    required property string filePath
                    required property string fileName
                    width: 340
                    height: 220

                    ClippingRectangle {
                        anchors.centerIn: parent
                        width: 310
                        height: 180
                        radius: 16
                        color: "#1a1115"
                        border.width: 3
                        border.color: area.containsMouse ? "#ff9a3c" : "#33ff9a3c"
                        scale: area.containsMouse ? 1.05 : 1
                        Behavior on scale { NumberAnimation { duration: 150 } }

                        Image {
                            anchors.fill: parent
                            source: "file://" + cell.filePath + "/wallpaper.jpg"
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 620
                            asynchronous: true
                        }
                    }
                    Text {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                        text: cell.fileName
                        color: "#f3dde1"
                        font.pixelSize: 13
                        width: 300
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: win.apply(cell.filePath)
                    }
                }
            }
        }
    }
}
QML

f="$HOME/.config/hypr/custom/keybinds.lua"
touch "$f"
grep -q 'qs -c themes' "$f" || printf '\nhl.bind("CTRL + ALT + W", hl.dsp.exec_cmd("qs -c themes -n"))\n' >> "$f"
echo "Done. Press CTRL+ALT+W to pick a theme."
