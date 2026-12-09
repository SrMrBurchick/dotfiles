import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets

import "root:./Components/Base/"
import "root:./Configs"
import "root:./Services/"
import "root:./Components/Base/"
import "root:./Components/Bar/DashBoard/Media"

Item {
    id: root

    property string text: ""
    property bool hovered: false
    property bool active: false

    // The center Play/Pause button is slightly larger and more prominent
    // than Previous/Next.
    property bool primary: false

    signal buttonClicked()

    implicitWidth: root.primary ? 44 : 34
    implicitHeight: root.primary ? 44 : 34

    Rectangle {
        id: background

        anchors.fill: parent

        radius: width / 2

        color: root.hovered
            ? Config.colors.surfaceAlt
            : "transparent"

        border.width: root.hovered ? 1 : 0

        border.color: Config.colors.lavender

        scale: root.hovered ? 1.1 : 1.0

        Behavior on scale {
            NumberAnimation {
                duration: 150
                easing.type: Easing.OutCubic
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: 150
            }
        }

        BaseText {
            anchors.centerIn: parent

            text: root.text

            font.pixelSize: root.primary ? 20 : 15
            font.bold: true

            color: root.hovered
                ? Config.colors.lavender
                : Config.colors.foreground

            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onEntered: root.hovered = true
        onExited: root.hovered = false
        onClicked: root.buttonClicked()
    }
}
