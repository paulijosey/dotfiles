import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// LED mode of the case fans, set through ml4w/scripts/fan-lights.
// Hidden without ~/.scripts/paul-fan-led, which that script runs.
RowLayout {
    id: root

    property bool isOpen: false
    property bool available: false
    property string mode: ""

    readonly property string home: Quickshell.env("HOME")

    visible: available

    Process {
        command: ["sh", "-c", "[ -x ~/.scripts/paul-fan-led ] && command -v liquidctl >/dev/null || exit 1; cat ~/.local/state/fan-led 2>/dev/null; exit 0"]
        running: root.isOpen
        stdout: StdioCollector {
            onStreamFinished: if (!apply.running) root.mode = this.text.trim().split(" ")[0]
        }
        onExited: code => root.available = code === 0
    }

    Process {
        id: apply
        command: ["sh", "-c", "err=$(\"$1\" \"$2\" 2>&1) || { notify-send 'Fan lights' \"$err\"; exit 1; }",
            "sh", root.home + "/.config/ml4w/scripts/fan-lights", selector.requested]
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
