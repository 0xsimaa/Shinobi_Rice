#!/usr/bin/env bash
# Shinobi desktop: Ops card (target, VPN IP, to-do) + cava visualizer
set -e
d="$HOME/.config/quickshell/ops"
mkdir -p "$d" "$HOME/.local/state"

cat > "$d/cava.conf" <<'CAVA'
[general]
bars = 28
framerate = 30

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100
bar_delimiter = 59
CAVA

cat > "$d/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    property string vpnIp: ""
    property var levels: []

    function copy(t) { if (t) Quickshell.execDetached(["wl-copy", t]) }

    // saved across restarts
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/shinobi-ops.json"
        blockLoading: true
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: store
            property string target: ""
            property var todos: []
        }
    }

    Process {
        id: vpn
        command: ["sh", "-c", "ip -4 -o addr show | awk '$2 ~ /^tun/ {sub(\"/.*\",\"\",$4); print $4; exit}'"]
        stdout: StdioCollector { onStreamFinished: root.vpnIp = text.trim() }
    }
    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: vpn.running = true
    }

    Process {
        running: true
        command: ["cava", "-p", Quickshell.shellDir + "/cava.conf"]
        stdout: SplitParser {
            onRead: line => root.levels = line.split(";").filter(s => s !== "").map(Number)
        }
    }

    component Label: Text {
        color: "#ff9aa8"
        font.pixelSize: 11
        font.letterSpacing: 2
    }

    component Field: Rectangle {
        width: parent.width
        height: 32
        radius: 9
        color: "#2a1b21"
    }

    component CopyButton: Text {
        id: cb
        property string value
        property bool done: false
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        text: done ? "✓" : "⧉"
        color: "#ff9a3c"
        font.pixelSize: 16
        Timer { id: reset; interval: 1200; onTriggered: cb.done = false }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            onClicked: { root.copy(cb.value); cb.done = true; reset.restart() }
        }
    }

    // Ops card, right side below the clock
    PanelWindow {
        anchors { top: true; right: true }
        margins { top: 260; right: 12 }
        implicitWidth: 290
        implicitHeight: card.height
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        Rectangle {
            id: card
            width: parent.width
            height: col.implicitHeight + 28
            radius: 18
            color: "#ee1a1115"
            border.color: "#55ff9a3c"

            Column {
                id: col
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                spacing: 8

                Text { text: "忍  OPS"; color: "#ff9a3c"; font.pixelSize: 16; font.bold: true }

                Label { text: "TARGET" }
                Field {
                    TextInput {
                        id: targetInput
                        anchors { fill: parent; leftMargin: 10; rightMargin: 34 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#f3dde1"
                        font.family: "monospace"
                        font.pixelSize: 13
                        clip: true
                        selectByMouse: true
                        text: store.target
                        onTextEdited: store.target = text
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !targetInput.text
                            text: "Enter target IP"
                            color: "#66f3dde1"
                            font.pixelSize: 12
                        }
                    }
                    CopyButton { value: store.target }
                }

                Label { text: "VPN · tun" }
                Field {
                    Rectangle {
                        id: dot
                        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                        width: 8; height: 8; radius: 4
                        color: root.vpnIp ? "#7ddc8a" : "#e0303d"
                    }
                    Text {
                        anchors { left: dot.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
                        text: root.vpnIp || "VPN off"
                        color: "#f3dde1"
                        font.family: "monospace"
                        font.pixelSize: 13
                    }
                    CopyButton { value: root.vpnIp; visible: root.vpnIp !== "" }
                }

                Label { text: "TO-DO" }
                ListView {
                    width: parent.width
                    height: Math.min(contentHeight, 130)
                    clip: true
                    model: store.todos
                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        width: ListView.view.width
                        height: 26

                        Text {
                            anchors { left: parent.left; right: remove.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                            text: (row.modelData.done ? "☑  " : "☐  ") + row.modelData.text
                            color: row.modelData.done ? "#77f3dde1" : "#f3dde1"
                            font.pixelSize: 13
                            font.strikeout: row.modelData.done
                            elide: Text.ElideRight
                            MouseArea {
                                anchors.fill: parent
                                onClicked: store.todos = store.todos.map((t, i) =>
                                    i === row.index ? { text: t.text, done: !t.done } : t)
                            }
                        }
                        Text {
                            id: remove
                            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                            text: "✕"
                            color: "#88ff9aa8"
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                onClicked: store.todos = store.todos.filter((t, i) => i !== row.index)
                            }
                        }
                    }
                }
                Field {
                    TextInput {
                        id: todoInput
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#f3dde1"
                        font.pixelSize: 13
                        clip: true
                        onAccepted: {
                            if (!text.trim()) return
                            store.todos = store.todos.concat([{ text: text.trim(), done: false }])
                            text = ""
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !todoInput.text
                            text: "+ Add task, press Enter"
                            color: "#66f3dde1"
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }

    // cava, bottom right; clicks pass through it
    PanelWindow {
        anchors { bottom: true; right: true }
        margins { bottom: 10; right: 12 }
        implicitWidth: 390
        implicitHeight: 130
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        mask: Region {}

        Row {
            anchors { bottom: parent.bottom; right: parent.right }
            spacing: 5
            Repeater {
                model: root.levels.length
                Rectangle {
                    required property int index
                    anchors.bottom: parent.bottom
                    width: 9
                    radius: 3
                    height: Math.max(3, (root.levels[index] || 0) * 1.3)
                    color: "#ff9a3c"
                    opacity: 0.85
                }
            }
        }
    }
}
QML

# autostart
f="$HOME/.config/hypr/custom/execs.lua"
touch "$f"
grep -q 'qs -c ops' "$f" || printf '\nhl.on("hyprland.start", function() hl.exec_cmd("qs -c ops -d") end)\n' >> "$f"
echo "Done."
