#!/usr/bin/env bash
# Gives the top bar the same layout as the side bar
set -e
q="$HOME/.config/quickshell"
d="$q/shinobi/modules/ii/bar"
[ -f "$d/BarContent.qml" ] || { echo "BarContent.qml not found"; exit 1; }
[ -f "$d/BarContent.qml.orig" ] || cp "$d/BarContent.qml" "$d/BarContent.qml.orig"

python3 - "$d" <<'PY'
import re, sys
from pathlib import Path
d = Path(sys.argv[1])
src = (d / "BarContent.qml.orig").read_text()

def block(text, start, repl, count=1):
    """replace a whole QML block starting at regex `start` (brace matched)"""
    done = 0
    while done < count:
        m = re.search(start, text)
        if not m:
            sys.exit(f"Block not found: {start}. Nothing was changed.")
        i, depth = text.index("{", m.start()), 0
        while True:
            depth += {"{": 1, "}": -1}.get(text[i], 0)
            i += 1
            if depth == 0:
                break
        text = text[:m.start()] + repl + text[i:]
        done += 1
    return text

def sub(old, new, text):
    if old not in text:
        sys.exit(f"Line not found: {old}. Nothing was changed.")
    return text.replace(old, new, 1)

src = block(src, r"ScrollHint\s*\{", "", 2)
src = block(src, r"LeftSidebarButton\s*\{ // Left", """TopAvatar {
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: Appearance.rounding.screenRounding
                Layout.rightMargin: 12
            }

            TopSlider {
                Layout.alignment: Qt.AlignVCenter
                Layout.rightMargin: 12
                icon: (Audio.sink?.audio?.muted ?? false) ? "volume_off" : "volume_up"
                value: Audio.sink?.audio?.volume ?? 0
                onMoved: v => { if (Audio.sink?.audio) Audio.sink.audio.volume = v }
                onIconClicked: { if (Audio.sink?.audio) Audio.sink.audio.muted = !Audio.sink.audio.muted }
            }

            TopSlider {
                Layout.alignment: Qt.AlignVCenter
                icon: "brightness_6"
                value: root.brightnessMonitor?.brightness ?? 0
                onMoved: v => root.brightnessMonitor?.setBrightness(v)
            }""")
src = block(src, r"ActiveWindow\s*\{", "Item { Layout.fillWidth: true }")
src = block(src, r"Media\s*\{", "")
src = block(src, r"UtilButtons\s*\{", "")
src = block(src, r"// Weather\s*Loader\s*\{", "")
src = sub("implicitWidth: root.centerSideModuleWidth\n", "\n", src)
src = sub("implicitWidth: root.centerSideModuleWidth\n", "implicitWidth: rightCenterGroupContent.implicitWidth\n", src)

# power button sits in the right corner
src = sub("Layout.rightMargin: Appearance.rounding.screenRounding\n                Layout.fillWidth: false",
          "Layout.rightMargin: 0\n                Layout.fillWidth: false", src)
src = sub("RippleButton { // Right sidebar button", """TopPower {
                Layout.alignment: Qt.AlignVCenter
                Layout.rightMargin: Appearance.rounding.screenRounding
            }

            RippleButton { // Right sidebar button""", src)

src = src.rstrip()[:-1] + """
    TopMusic {
        anchors {
            left: middleSection.right
            leftMargin: 8
            verticalCenter: parent.verticalCenter
        }
    }
}
"""
(d / "BarContent.qml").write_text(src)

(d / "TopAvatar.qml").write_text('''import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.modules.common

ClippingRectangle {
    implicitWidth: 30
    implicitHeight: 30
    radius: 10
    color: Appearance.colors.colLayer1
    border.width: 2
    border.color: "#ff9a3c"

    Image {
        anchors.fill: parent
        source: "file://" + Quickshell.env("HOME") + "/Pictures/avatar.jpg"
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(120, 120)
        mipmap: true
    }
}
''')

(d / "TopSlider.qml").write_text('''import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Row {
    id: root
    property string icon
    property real value: 0
    signal moved(real v)
    signal iconClicked()
    spacing: 6

    function clamp(v) { return Math.max(0, Math.min(1, v)) }

    Item {
        width: 18
        height: 24
        MaterialSymbol {
            anchors.centerIn: parent
            text: root.icon
            iconSize: 16
            color: Appearance.colors.colOnLayer0
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.iconClicked()
        }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 80
        height: 8
        radius: 4
        color: Appearance.colors.colLayer1

        Rectangle {
            width: parent.width * root.clamp(root.value)
            height: parent.height
            radius: 4
            color: "#ff9a3c"
        }
        MouseArea {
            anchors.fill: parent
            anchors.topMargin: -10
            anchors.bottomMargin: -10
            preventStealing: true
            function set(x) { root.moved(root.clamp(x / width)) }
            onPressed: e => set(e.x)
            onPositionChanged: e => { if (pressed) set(e.x) }
            onWheel: w => root.moved(root.clamp(root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05)))
        }
    }
}
''')

(d / "TopMusic.qml").write_text('''import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets
import qs.services

Rectangle {
    id: root
    readonly property var player: MprisController.activePlayer
    implicitWidth: row.implicitWidth + 8
    implicitHeight: 32
    radius: 12
    color: Appearance.colors.colLayer1

    component Btn: Item {
        id: btn
        property string icon
        signal clicked()
        width: 22
        height: 28
        MaterialSymbol {
            anchors.centerIn: parent
            fill: 1
            text: btn.icon
            iconSize: 17
            color: area.containsMouse ? "#ff9a3c" : Appearance.colors.colOnLayer1
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: btn.clicked()
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 2

        ClippingRectangle {
            width: 28
            height: 28
            radius: 9
            color: Appearance.colors.colLayer2

            Image {
                anchors.fill: parent
                source: "file://" + Quickshell.env("HOME") + "/Pictures/music.jpg"
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(112, 112)
            }
            Image {
                anchors.fill: parent
                visible: root.player?.isPlaying ?? false
                source: root.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(84, 84)
                asynchronous: true
            }
        }

        Btn { icon: "skip_previous"; onClicked: root.player?.previous() }
        Btn { icon: (root.player?.isPlaying ?? false) ? "pause" : "play_arrow"; onClicked: root.player?.togglePlaying() }
        Btn { icon: "skip_next"; onClicked: root.player?.next() }
    }
}
''')

(d / "TopPower.qml").write_text('''import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: root
    property bool armed: false
    implicitWidth: 28
    implicitHeight: 28
    radius: 14
    color: armed ? "#e0303d" : area.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"

    MaterialSymbol {
        anchors.centerIn: parent
        text: "power_settings_new"
        iconSize: 18
        color: root.armed ? "#ffffff" : "#ff9a3c"
    }
    Timer {
        id: disarm
        interval: 3000
        onTriggered: root.armed = false
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            if (root.armed) {
                Quickshell.execDetached(["systemctl", "poweroff"])
            } else {
                root.armed = true
                disarm.restart()
            }
        }
    }
}
''')
PY

# theme accent: current colour now, and follow future theme changes
accent=$(cat "$HOME/.local/state/shinobi-accent" 2>/dev/null || echo ff9a3c)
[[ "$accent" =~ ^[0-9a-fA-F]{6}$ ]] && sed -i "s/#ff9a3c/#$accent/g" "$d"/Top*.qml
a="$q/themes/apply.sh"
if [ -f "$a" ] && ! grep -q 'ii/bar/Top' "$a"; then
    sed -i 's|"$q"/shinobi/modules/ii/overview/OverviewWidget.qml; do|"$q"/shinobi/modules/ii/bar/Top*.qml "$q"/shinobi/modules/ii/overview/OverviewWidget.qml; do|' "$a"
fi

qs kill -c shinobi || true
qs -c shinobi -d
echo "Done."
