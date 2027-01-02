import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// LED mode of the case fans, set through ml4w/scripts/fan-lights.
// Hidden without liquidctl or a supported controller.
RowLayout {
    id: root

    property bool isOpen: false
    property bool available: false
    property string mode: ""

    readonly property string script: Quickshell.env("HOME") + "/.config/ml4w/scripts/fan-lights"

    visible: available

    Process {
        command: [root.script, "get"]
        running: root.isOpen
        stdout: StdioCollector {
            onStreamFinished: if (!apply.running) root.mode = this.text.trim()
        }
        onExited: code => root.available = code === 0
    }

    Process {
        id: apply
        command: ["sh", "-c", "err=$(\"$1\" \"$2\" 2>&1) || { notify-send 'Fan lights' \"$err\"; exit 1; }",
            "sh", root.script, selector.requested]
        onExited: code => {
            if (code === 0)
                root.mode = selector.requested
            else
                selector.sync()
        }
    }

    Text { text: "Fan Lights"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: 16 }
    Item { Layout.fillWidth: true }
    DeviceSelector {
        id: selector
        property string requested: ""

        Layout.preferredWidth: 170
        enabled: !apply.running
        opacity: enabled ? 1 : 0.5
        devices: [
            { name: "off", desc: "Off" },
            { name: "wallpaper", desc: "Wallpaper" },
            { name: "on", desc: "Teal and pink" },
            { name: "teal", desc: "Teal" },
            { name: "pink", desc: "Pink" },
            { name: "amd", desc: "Red" },
            { name: "wave", desc: "Wave" },
            { name: "pulse", desc: "Pulse" },
            { name: "shift", desc: "Shift" },
            { name: "rainbow", desc: "Rainbow" },
            { name: "rainbow2", desc: "Rainbow 2" }
        ]
        current: root.mode
        onPicked: name => {
            requested = name
            apply.running = true
        }
    }
    Item { implicitWidth: 28 }
}
