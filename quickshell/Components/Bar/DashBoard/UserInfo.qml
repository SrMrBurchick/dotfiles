import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets

import "root:./Components/Base/"
import "root:./Configs"

Item {
    id: root

    readonly property string fetchScriptPath:
        "~/.config/quickshell/Scripts/system_fetch.py"

    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight

    ColumnLayout {
        id: content

        anchors.centerIn: parent

        spacing: 10

        ClippingRectangle {
            Layout.preferredWidth: 92
            Layout.preferredHeight: 92
            Layout.alignment: Qt.AlignHCenter

            radius: width / 2

            color: Config.colors.surfaceAlt

            Image {
                anchors.fill: parent
                source: "root:./Resources/avatar.jpg"

                fillMode: Image.PreserveAspectCrop
            }
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 3

            BaseText {
                id: userName

                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter

                color: Config.colors.foreground
                font.bold: true
                font.pixelSize: Config.font.size.large
            }

            BaseText {
                id: desktop

                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter

                color: Config.colors.lavender
                font.bold: false
                font.pixelSize: Config.font.size.normal
            }

            BaseText {
                id: uptime

                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter

                color: Config.colors.textMuted
                font.bold: false
                font.pixelSize: Config.font.size.small
            }
        }

        // Small personality detail — a short accent line and distro tag.
        Rectangle {
            Layout.preferredWidth: 26
            Layout.preferredHeight: 2
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 2

            radius: 1

            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Config.colors.pink }
                GradientStop { position: 1.0; color: Config.colors.lavender }
            }
        }

        BaseText {
            Layout.alignment: Qt.AlignHCenter
            horizontalAlignment: Text.AlignHCenter

            text: "Arch Linux"
            color: Config.colors.textMuted
            font.bold: false
            font.pixelSize: Config.font.size.small
        }
    }

    onVisibleChanged: {
        if (visible)
            fetchProc.running = true
    }

    Process {
        id: fetchProc

        command: ["sh", "-c", root.fetchScriptPath]

        stdout: StdioCollector {
            onStreamFinished: {
                const info = JSON.parse(this.text)

                userName.text = info.user
                desktop.text = info.desktop_env
                uptime.text = info.uptime
            }
        }
    }
}
