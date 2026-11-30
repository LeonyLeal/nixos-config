pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: shell

    readonly property bool leaving: Quickshell.env("SAMURAI_TRANSITION_MODE") === "logout"
    property int elapsed: 0

    Timer {
        interval: 16
        running: true
        repeat: true
        property double started: Date.now()
        onTriggered: {
            shell.elapsed = Date.now() - started;
            if (shell.elapsed >= (shell.leaving ? 1250 : 1750))
                Qt.quit();
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: root
            required property var modelData

            screen: modelData
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}
            color: "transparent"

            Item {
                anchors.fill: parent
                opacity: shell.leaving ? 1 : Math.min(1, Math.max(0, (1750 - shell.elapsed) / 300))

                Rectangle {
                    anchors.fill: parent
                    color: "#172d36"
                }

                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    source: shell.leaving ? "mishima-saida.png" : "mishima-inicio.png"
                }

                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    source: shell.leaving ? "" : "mishima-primeira-passada.png"
                    opacity: shell.elapsed >= 360 && !shell.leaving ? 1 : 0
                }

                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    source: shell.leaving ? "" : "mishima-portal-pintado.png"
                    opacity: shell.leaving ? 0 : Math.min(1, Math.max(0, (shell.elapsed - 530) / 270))
                }

                Text {
                    x: parent.width * 0.061
                    y: parent.height * 0.105
                    width: parent.width * 0.78
                    text: shell.leaving ? "Até logo." : "Bom ter você de volta."
                    color: shell.leaving ? "#fdf8ef" : "#193542"
                    font.family: "Liberation Serif"
                    font.pixelSize: Math.max(23, parent.height * 0.044)
                    wrapMode: Text.WordWrap
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: parent.width * 0.078
                    y: parent.height * 0.566
                    text: "Mishima · Utagawa Hiroshige"
                    color: "#fdf8ef"
                    font.family: "Inter"
                    font.pixelSize: Math.max(12, parent.height * 0.0167)
                }
            }
        }
    }
}
