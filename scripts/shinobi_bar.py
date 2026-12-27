#!/usr/bin/env python3
"""Shinobi side bar: avatar, volume/brightness sliders, music controls."""
import re, shutil, sys
from pathlib import Path

home = Path.home()
d = home / ".config/quickshell/shinobi/modules/ii/verticalBar"
main = d / "VerticalBarContent.qml"
backup = d / "VerticalBarContent.qml.orig"
if not main.exists():
    sys.exit(f"File not found: {main}")

# avatar image
avatar = home / "Pictures/avatar.jpg"
if not avatar.exists():
    sys.exit("Put your picture at ~/Pictures/avatar.jpg first.")

# default picture for the music card
music = home / "Pictures/music.jpg"
if not music.exists():
    shutil.copy(avatar, music)

# always patch from the untouched original, so re-running is safe
if not backup.exists():
    shutil.copy(main, backup)
src = backup.read_text()

def sub(pattern, repl, text, what):
    new, n = re.subn(pattern, lambda m: repl, text, count=1, flags=re.S)
    if n != 1:
        sys.exit(f"Could not find the '{what}' block. Nothing was changed.")
    return new

src = sub(r"Bar\.LeftSidebarButton\s*\{.*?colBackground:[^\n]*\n\s*\}", """BarAvatar {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Appearance.sizes.hyprlandGapsOut + 2
            }""", src, "top button")

src = sub(r"Item\s*\{\s*Layout\.fillHeight:\s*true\s*\}", """BarSlider {
                Layout.alignment: Qt.AlignHCenter
                icon: (Audio.sink?.audio?.muted ?? false) ? "volume_off" : "volume_up"
                value: Audio.sink?.audio?.volume ?? 0
                onMoved: v => { if (Audio.sink?.audio) Audio.sink.audio.volume = v }
                onIconClicked: { if (Audio.sink?.audio) Audio.sink.audio.muted = !Audio.sink.audio.muted }
            }

            BarSlider {
                Layout.alignment: Qt.AlignHCenter
                icon: "brightness_6"
                value: root.brightnessMonitor?.brightness ?? 0
                onMoved: v => root.brightnessMonitor?.setBrightness(v)
            }

            Item {
                Layout.fillHeight: true
            }""", src, "top spacer")

# old small media circle is replaced by the new music card
src = sub(r"\s*HorizontalBarSeparator\s*\{\s*\}\s*VerticalMedia\s*\{[^}]*\}", "", src, "old media")

# power button under the bluetooth icon
src = sub(r"Layout\.bottomMargin:\s*Appearance\.rounding\.screenRounding", "Layout.bottomMargin: 0", src, "bottom margin")
src = sub(r"\n\s*\}\s*\n\s*\}\s*\n\s*\}\s*\Z", """

            BarPower {
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: 8
            }
        }
    }
}""", src.rstrip(), "bottom section")

src = src.rstrip()
if not src.endswith("}"):
    sys.exit("Unexpected end of file. Nothing was changed.")
src = src[:-1] + """
    BarMusic {
        anchors {
            top: middleSection.bottom
            topMargin: 8
            horizontalCenter: parent.horizontalCenter
        }
    }
}
"""

(d / "BarAvatar.qml").write_text('''import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.modules.common

ClippingRectangle {
    implicitWidth: 36
    implicitHeight: 36
    radius: 12
    color: Appearance.colors.colLayer1
    border.width: 2
    border.color: "#ff9a3c"

    Image {
        anchors.fill: parent
        source: "file://" + Quickshell.env("HOME") + "/Pictures/avatar.jpg"
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(144, 144)
        smooth: true
        mipmap: true
    }
}
''')

(d / "BarSlider.qml").write_text('''import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Column {
    id: root
    property string icon
    property real value: 0
    signal moved(real v)
    signal iconClicked()
    spacing: 4

    function clamp(v) { return Math.max(0, Math.min(1, v)) }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 24
        height: 18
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
        anchors.horizontalCenter: parent.horizontalCenter
        width: 8
        height: 56
        radius: 4
        color: Appearance.colors.colLayer1

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * root.clamp(root.value)
            radius: 4
            color: "#ff9a3c"
        }
        MouseArea {
            anchors.fill: parent
            anchors.leftMargin: -10
            anchors.rightMargin: -10
            preventStealing: true
            function set(y) { root.moved(root.clamp(1 - y / height)) }
            onPressed: e => set(e.y)
            onPositionChanged: e => { if (pressed) set(e.y) }
            onWheel: w => root.moved(root.clamp(root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05)))
        }
    }
}
''')

(d / "BarMusic.qml").write_text('''import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets
import qs.services

Rectangle {
    id: root
    readonly property var player: MprisController.activePlayer
    implicitWidth: 36
    implicitHeight: column.implicitHeight + 8
    radius: 14
    color: Appearance.colors.colLayer1

    component Btn: Item {
        id: btn
        property string icon
        signal clicked()
        width: 32
        height: 22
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

    Column {
        id: column
        anchors.centerIn: parent
        spacing: 2

        ClippingRectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 30
            height: 30
            radius: 10
            color: Appearance.colors.colLayer2

            MaterialSymbol {
                anchors.centerIn: parent
                text: "music_note"
                iconSize: 17
                color: Appearance.colors.colOnLayer1
            }
            // default picture, shown when nothing is playing
            Image {
                anchors.fill: parent
                source: "file://" + Quickshell.env("HOME") + "/Pictures/music.jpg"
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(120, 120)
            }
            // song cover on top, only while playing
            Image {
                anchors.fill: parent
                visible: root.player?.isPlaying ?? false
                source: root.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(90, 90)
                asynchronous: true
            }
        }

        Btn { icon: "skip_previous"; onClicked: root.player?.previous() }
        Btn { icon: (root.player?.isPlaying ?? false) ? "pause" : "play_arrow"; onClicked: root.player?.togglePlaying() }
        Btn { icon: "skip_next"; onClicked: root.player?.next() }
    }
}
''')

(d / "BarPower.qml").write_text('''import QtQuick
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

main.write_text(src)
print("Done. Now restart shinobi.")
