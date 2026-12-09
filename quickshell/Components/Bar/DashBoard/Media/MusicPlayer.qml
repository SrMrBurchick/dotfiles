import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets

import "root:./Services/"
import "root:./Components/Base/"
import "root:./Components/Bar/DashBoard/Media"
import "root:./Configs"

ColumnLayout {
    id: root
    anchors.fill: parent
    anchors.margins: 10

    spacing: 10

    ScrollingText {
        id: title

        Layout.fillWidth: true

        text: (Players.active?.trackTitle ?? qsTr("No media"))
              || qsTr("Unknown title")

        color: Config.colors.foreground

        font.bold: true
        font.pixelSize: Config.font.size.larger

        animationDuration: 5000
        pauseDuration: 1200
    }

    BaseText {
        Layout.fillWidth: true

        text: Players.active?.trackArtist ?? ""

        horizontalAlignment: Text.AlignHCenter

        color: Config.colors.lavender
        font.bold: false
        font.pixelSize: Config.font.size.normal

        elide: Text.ElideRight
    }
    Item {
        id: coverContainer
        Layout.fillWidth: true
        Layout.fillHeight: true

        property url currentArtUrl: ""
        function updateArt() {
            const url = Players.active?.trackArtUrl ?? ""

            if (url !== "")
                currentArtUrl = url
        }

        Connections {
            target: Players.active

            function onTrackArtUrlChanged() {
                coverContainer.updateArt()
            }
        }

        Component.onCompleted: {
            updateArt()
        }

        Item {
            id: vinyl

            anchors.centerIn: parent

            width: 160
            height: 160

            transformOrigin: Item.Center

            // Vinyl itself
            Image {
                anchors.fill: parent

                source: "root:./Resources/vinyl.png"

                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }

            // Album artwork in the center
            ClippingRectangle {
                anchors.centerIn: parent

                width: 78
                height: 78

                radius: width / 2

                color: Config.colors.surfaceAlt

                Image {
                    anchors.fill: parent

                    source: coverContainer.currentArtUrl
                    //source: Players.active?.trackArtUrl ?? ""

                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    smooth: true
                    mipmap: true
                }
            }

            // Center spindle hole
            Rectangle {
                anchors.centerIn: parent

                width: 7
                height: 7

                radius: width / 2

                color: Config.colors.background
            }

            RotationAnimation on rotation {
                id: vinylRotation

                from: 0
                to: 360

                duration: 8000
                loops: Animation.Infinite

                running: Players.active?.isPlaying ?? false
            }
        }
    }
    //Item {
    //    id: coverContainer
    //
    //    Layout.fillWidth: true
    //    Layout.fillHeight: true
    //
    //    property url currentArtUrl: ""
    //
    //    function updateArt() {
    //        const url = Players.active?.trackArtUrl ?? ""
    //
    //        if (url !== "")
    //            currentArtUrl = url
    //    }
    //
    //    Connections {
    //        target: Players.active
    //
    //        function onTrackArtUrlChanged() {
    //            coverContainer.updateArt()
    //        }
    //    }
    //
    //    Component.onCompleted: {
    //        updateArt()
    //    }
    //
    //    ClippingRectangle {
    //        anchors.centerIn: parent
    //
    //        width: 150
    //        height: 150
    //
    //        radius: 18
    //        color: Config.colors.surfaceAlt
    //
    //        Image {
    //            id: cover
    //
    //            anchors.fill: parent
    //
    //            source: coverContainer.currentArtUrl
    //            fillMode: Image.PreserveAspectCrop
    //
    //            asynchronous: true
    //            cache: true
    //        }
    //    }
    //}

    RowLayout {
        Layout.alignment: Qt.AlignHCenter

        spacing: 10

        ControlButton {
            text: ""

            onButtonClicked: {
                Players.active?.previous()
            }
        }

        ControlButton {
            primary: true

            text: Players.active?.isPlaying ? "" : ""

            onButtonClicked: {
                Players.active?.togglePlaying()
            }
        }

        ControlButton {
            text: ""

            onButtonClicked: {
                Players.active?.next()
            }
        }
    }

    Component.onCompleted: {
        coverContainer.updateArt()
    }
}
