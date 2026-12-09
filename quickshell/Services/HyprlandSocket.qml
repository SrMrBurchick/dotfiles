pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQml

import "root:./Configs"

Singleton {
    id: root

    property string currentKbLayout: "English (US)"
    property string keyboardName: ""
    property bool snapshotPending: true
    property var pendingLayouts: Object.create(null)

    function isEligibleKeyboard(name) {
        return typeof name === "string" && name.trim().length > 0
            && !name.startsWith("hl-virtual-keyboard-")
    }

    function initializeLayout(output) {
        const layouts = Object.create(null)
        if (output) {
            try {
                const keyboards = JSON.parse(output)?.keyboards
                if (Array.isArray(keyboards)) {
                    for (const keyboard of keyboards) {
                        if (isEligibleKeyboard(keyboard?.name)
                                && typeof keyboard.active_keymap === "string"
                                && keyboard.active_keymap.trim()) {
                            layouts[keyboard.name] = keyboard.active_keymap
                        }
                    }
                }
            } catch (error) {
                // Keep the default or use a valid event received during startup.
            }
        }

        // The latest event for each device takes precedence over the snapshot.
        Object.assign(layouts, pendingLayouts)
        const names = Object.keys(layouts).sort()
        keyboardName = layouts[Config.preferredKeyboardName] !== undefined
            ? Config.preferredKeyboardName
            : (names.find(name => name.endsWith("-keyboard")) ?? names[0] ?? "")
        if (keyboardName)
            currentKbLayout = layouts[keyboardName]

        pendingLayouts = Object.create(null)
        snapshotPending = false
    }

    Connections {
        target: Hyprland

        function onRawEvent(event: HyprlandEvent): void {
            if (event.name !== "activelayout")
                return

            const separator = event.data.indexOf(",")
            if (separator < 1)
                return

            const name = event.data.slice(0, separator)
            const layout = event.data.slice(separator + 1).trim()
            if (!root.isEligibleKeyboard(name) || !layout)
                return

            if (root.snapshotPending) {
                root.pendingLayouts[name] = layout
            } else if (!root.keyboardName || name === root.keyboardName) {
                root.keyboardName = name
                root.currentKbLayout = layout
            }
        }
    }

    Process {
        command: ["hyprctl", "-j", "devices"]
        running: true

        stdout: StdioCollector {
            id: deviceOutput
        }

        onExited: (exitCode, exitStatus) => root.initializeLayout(
            exitCode === 0 && exitStatus === 0 ? deviceOutput.text : ""
        )

        // A failed process launch does not emit exited.
        onRunningChanged: {
            if (!running && root.snapshotPending)
                root.initializeLayout("")
        }
    }
}
