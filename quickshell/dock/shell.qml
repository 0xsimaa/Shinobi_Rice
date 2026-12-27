import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    PanelWindow {
        id: win
        anchors { left: true; right: true; bottom: true }
        implicitHeight: 150
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay

        readonly property int slot: 60
        property bool shown: false
        FileView {
            id: cfg
            path: Quickshell.env("HOME") + "/.config/shinobi/dock.json"
            blockLoading: true
            watchChanges: true
            onFileChanged: reload()
        }
        property var pinned: { try { return JSON.parse(cfg.text()) } catch (e) { return [] } }

        // "app" is a regular expression for the window class
        function matches(app, id) {
            try { return new RegExp("^(?:" + app + ")$", "i").test(id) } catch (e) { return false }
        }
        function iconFor(id) {
            const entry = DesktopEntries.heuristicLookup ? DesktopEntries.heuristicLookup(id) : null
            return entry && entry.icon ? entry.icon : id
        }
        property var apps: {
            const list = pinned.slice()
            for (const t of ToplevelManager.toplevels.values)
                if (t.appId && !list.some(a => win.matches(a.app, t.appId)))
                    list.push({ name: t.appId, cmd: "", icon: win.iconFor(t.appId),
                                app: t.appId.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") })
            return list
        }

        mask: Region {
            item: edge
            Region { item: zone }
        }
        Item { id: edge; y: parent.height - 3; width: parent.width; height: 3 }
        Item {
            id: zone
            x: bg.x - 40; width: bg.width + 80
            height: win.shown ? parent.height : 0
            y: parent.height - height
        }

        Timer { id: hideTimer; interval: 350; onTriggered: win.shown = false }

        Item {
            anchors.fill: parent
            HoverHandler {
                id: hover
                onHoveredChanged: {
                    if (hovered) { hideTimer.stop(); win.shown = true }
                    else hideTimer.restart()
                }
            }

            Item {
                id: dock
                width: parent.width; height: parent.height
                y: win.shown ? 0 : height
                Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                Rectangle {
                    id: bg
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 8
                    width: row.width + 20
                    height: 70
                    radius: 24
                    color: "#b3241a1f"
                    border.color: "#40ffffff"
                }

                Row {
                    id: row
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: bg.bottom
                    anchors.bottomMargin: 10

                    Repeater {
                        model: win.apps
                        delegate: Item {
                            id: it
                            required property var modelData
                            required property int index
                            readonly property real baseCenter: (win.width - win.apps.length * win.slot) / 2 + (index + 0.5) * win.slot
                            readonly property real dist: Math.abs(hover.point.position.x - baseCenter)
                            property real zoom: hover.hovered && dist < 130 ? 1 + 0.6 * Math.pow(Math.cos(dist / 130 * Math.PI / 2), 2) : 1
                            Behavior on zoom { NumberAnimation { duration: 90 } }
                            readonly property var running: ToplevelManager.toplevels.values.find(t => win.matches(it.modelData.app, t.appId))

                            width: win.slot * zoom
                            height: 54
                            anchors.bottom: parent.bottom

                            IconImage {
                                id: img
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 4 + (it.zoom - 1) * 14
                                implicitSize: 44 * it.zoom
                                source: Quickshell.iconPath(it.modelData.icon, "application-x-executable")
                            }
                            Rectangle {
                                visible: it.running !== undefined
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: -5
                                width: 5; height: 5; radius: 3
                                color: "#ff9a3c"
                            }
                            Text {
                                visible: area.containsMouse
                                anchors.horizontalCenter: img.horizontalCenter
                                anchors.bottom: img.top
                                anchors.bottomMargin: 4
                                text: it.modelData.name
                                color: "#ffffff"
                                style: Text.Outline; styleColor: "#000000"
                                font.pixelSize: 12
                            }
                            MouseArea {
                                id: area
                                anchors.fill: img
                                hoverEnabled: true
                                onClicked: {
                                    if (it.running) it.running.activate()
                                    else if (it.modelData.cmd) Quickshell.execDetached(["sh", "-c", it.modelData.cmd])
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
