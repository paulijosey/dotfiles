import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// LED mode of the case fans, set by ~/.scripts/paul-fan-led. Hidden without that script.
RowLayout {
    id: root

    property bool isOpen: false
    property bool available: false
    property string mode: ""

    readonly property string script: Quickshell.env("HOME") + "/.scripts/paul-fan-led"
    // The controller can't report its mode, so the last one picked here is remembered.
    // The controller keeps it across power-offs too.
    readonly property string stateFile: Quickshell.env("HOME") + "/.local/state/fan-led"

    visible: available

    Process {
        command: ["sh", "-c", "[ -x \"$1\" ] && command -v liquidctl >/dev/null || exit 1; cat \"$2\" 2>/dev/null; exit 0",
            "sh", root.script, root.stateFile]
        running: root.isOpen
        stdout: StdioCollector {
            onStreamFinished: if (!apply.running) root.mode = this.text.trim()
        }
        onExited: code => root.available = code === 0
    }

    Process {
        id: apply
        // The script's exit code is 1 even on success, so any output counts as the error.
        command: ["sh", "-c", "err=$(\"$1\" \"$3\" 2>&1); [ -z \"$err\" ] || { notify-send 'Fan lights' \"$err\"; exit 1; }; mkdir -p \"${2%/*}\" && echo \"$3\" > \"$2\"",
            "sh", root.script, root.stateFile, selector.requested]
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
