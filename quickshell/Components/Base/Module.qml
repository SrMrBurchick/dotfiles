import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "root:./Components/Base/"
import "root:./Configs"

Control {
    id: root

    property bool isHovered: false

    // Presentation overrides — let callers dial an individual Module's
    // visual weight up or down instead of every Module looking identical.
    property bool drawBorder: true
    property real backgroundOpacity: Config.anim.appearance.baseOpacity
    property int radius: Config.sizes.moduleRadius

    property color idleBackgroundColor: Config.colors.moduleUnHoveredBG
    property color hoverBackgroundColor: Config.colors.moduleHoveredBG
    property color idleBorderColor: Config.colors.purpleDark
    property color hoverBorderColor: Config.colors.lavender

    property color bgColor: isHovered
        ? hoverBackgroundColor
        : idleBackgroundColor

    property color borderColor: isHovered
        ? hoverBorderColor
        : idleBorderColor

    leftPadding: Config.sizes.defaultPadding + 3
    rightPadding: Config.sizes.defaultPadding + 3

    topPadding: Config.sizes.defaultPadding
    bottomPadding: Config.sizes.defaultPadding
    //padding: Config.sizes.defaultPadding

    scale: isHovered ? 1.035 : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: Config.anim.appearance.baseAnimationTime
            easing.type: Easing.OutCubic
        }
    }

    Behavior on bgColor {
        ColorAnimation {
            duration: Config.anim.appearance.baseAnimationTime
        }
    }

    Behavior on borderColor {
        ColorAnimation {
            duration: Config.anim.appearance.baseAnimationTime
        }
    }

    background: Rectangle {
        color: root.bgColor

        opacity: root.backgroundOpacity

        radius: root.radius

        border.width: root.drawBorder ? 1 : 0
        border.color: root.borderColor
    }

    Layout.fillHeight: true
    Layout.margins: Config.sizes.defaultMargin

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true

        cursorShape: Qt.PointingHandCursor

        onClicked: {
            root.moduleClicked()
        }

        onEntered: {
            root.isHovered = true
            root.moduleHovered(true)
        }

        onExited: {
            root.isHovered = false
            root.moduleHovered(false)
        }
    }

    signal moduleClicked()
    signal moduleHovered(bool hovered)
}
