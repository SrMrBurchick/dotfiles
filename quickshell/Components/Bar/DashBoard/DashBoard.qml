import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Hyprland

import "root:./Components/Base/"
import "root:./Components/Bar/DashBoard"
import "root:./Components/Bar/DashBoard/Calendar"
import "root:./Components/Bar/DashBoard/Media"
import "root:./Configs"

RowLayout {
    id: root

    spacing: Config.sizes.baseSpacing * 2

    // Dynamically computed from the actual content instead of a hardcoded
    // constant, so the Popup (AppletWindow) always gets a correct hit-region
    // matching what's rendered, regardless of how the content grows/shrinks.

    // Integrated into the Dashboard surface rather than boxed in its own
    // card — the outer AppletWindow background already provides the frame.
    Module {
        id: userInfo

        drawBorder: false
        backgroundOpacity: 0.0

        Layout.preferredWidth: 170
        Layout.fillHeight: true

        contentItem: UserInfo {}
    }

    Rectangle {
        Layout.preferredWidth: 1
        Layout.fillHeight: true
        Layout.topMargin: 14
        Layout.bottomMargin: 14

        color: Config.colors.purpleDark
        opacity: 0.4
    }

    ColumnLayout {
        id: middle
        Layout.fillHeight: true

        spacing: Config.sizes.baseSpacing * 2

        // A "major card" — clearly present, but not competing with the
        // MusicPlayer for visual attention.
        Module {
            radius: Config.sizes.radiusLarge

            Layout.preferredWidth: 260
            Layout.fillHeight: true

            contentItem: Calendar {}
        }

        // A small utility row rather than another full card.
        Module {
            drawBorder: false
            backgroundOpacity: 0.35
            radius: Config.sizes.radiusSmall

            Layout.preferredWidth: 260
            Layout.preferredHeight: 56

            contentItem: SystemControll {}
        }
    }

    // The strongest visual element of the Dashboard.
    Module {
        id: musicModule

        radius: Config.sizes.radiusLarge
        backgroundOpacity: 1.0

        idleBackgroundColor: Config.colors.surface
        hoverBorderColor: Config.colors.pink

        Layout.preferredWidth: 300
        Layout.fillHeight: true

        contentItem: MusicPlayer {}
    }
}
