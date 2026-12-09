pragma Singleton

import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string engine: ""
    readonly property bool japaneseActive: engine === "mozc-on"

    Process {
        command: ["python3", Quickshell.shellPath("Scripts/ibus_watch.py")]
        running: true

        stdout: SplitParser {
            onRead: data => root.engine = data
        }

        onExited: root.engine = ""
    }
}
