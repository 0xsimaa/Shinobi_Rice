import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    PanelWindow {
        id: win
        anchors { left: true; top: true }
        margins { left: 8; top: 8 }
        implicitWidth: 260
        implicitHeight: col.implicitHeight + 20
        FileView {
            id: cfg
            path: Quickshell.env("HOME") + "/.config/shinobi/panel.json"
            blockLoading: true
            watchChanges: true
            onFileChanged: reload()
        }
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom

        IpcHandler {
            target: "panel"
            function toggle(): void { win.visible = !win.visible }
        }

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "#1a1115"
            border.color: "#55ff9aa8"
            focus: true
            Keys.onEscapePressed: win.visible = false

            Column {
                id: col
                x: 10; y: 10
                width: parent.width - 20
                spacing: 6

                ClippingRectangle {
                    width: parent.width; height: 140; radius: 10
                    color: "#2a1c22"
                    Image {
                        anchors.fill: parent
                        source: "file://" + Quickshell.env("HOME") + "/Pictures/shinobi.jpg"
                        fillMode: Image.PreserveAspectCrop
                    }
                }

                Repeater {
                    model: { try { return JSON.parse(cfg.text()) } catch (e) { return [] } }
                    delegate: Rectangle {
                        required property var modelData
                        width: col.width; height: 40; radius: 8
                        color: area.containsMouse ? "#33ff9aa8" : "transparent"

                        IconImage {
                            x: 10; anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 22
                            source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                        }
                        Text {
                            x: 44; anchors.verticalCenter: parent.verticalCenter
                            text: modelData.name
                            color: "#f3dde1"
                            font.family: "JetBrains Mono NF"
                            font.pixelSize: 14
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                Quickshell.execDetached(["sh", "-c", modelData.cmd])
                            }
                        }
                    }
                }
            }
        }
    }
}
