import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// Memory, swap and the usage of all local disks.
ColumnLayout {
    id: panel

    required property var memory
    property var disks: []

    width: 320
    spacing: 12

    function size(kib: real): string {
        let gib = kib / 1024 / 1024
        return gib.toFixed(gib < 100 ? 1 : 0) + " GiB"
    }

    Process {
        id: df
        command: ["df", "--local", "--output=source,size,used,avail,target",
            "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "overlay", "-x", "squashfs"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                // Btrfs subvolumes repeat the same disk; its first mount point stands for it.
                let seen = {}
                panel.disks = this.text.trim().split("\n").slice(1)
                    .map(line => line.match(/^(\S+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(.+)$/))
                    .filter(m => m && Number(m[2]) > 0 && !seen[m[1]] && (seen[m[1]] = true))
                    .map(m => ({ size: Number(m[2]), used: Number(m[3]), free: Number(m[4]), target: m[5] }))
            }
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: df.running = true
    }

    component Label: Text {
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 15
    }

    component Detail: Label {
        font.pixelSize: 12
        opacity: 0.7
    }

    Label { text: "Memory" }

    UsageBar {
        label: "RAM"
        percent: panel.memory.percent
        Detail { text: panel.size(panel.memory.used) + " of " + panel.size(panel.memory.total) + " used" }
    }

    UsageBar {
        visible: panel.memory.swapTotal > 0
        label: "Swap"
        percent: panel.memory.swapTotal > 0 ? Math.round(panel.memory.swapUsed * 100 / panel.memory.swapTotal) : 0
        Detail { text: panel.size(panel.memory.swapUsed) + " of " + panel.size(panel.memory.swapTotal) + " used" }
    }

    Label {
        Layout.topMargin: 4
        text: "Disks"
    }

    Repeater {
        model: panel.disks
        delegate: UsageBar {
            id: disk
            required property var modelData
            label: modelData.target === "/" ? "System" : modelData.target
            percent: Math.ceil(modelData.used * 100 / (modelData.used + modelData.free))
            Detail { text: panel.size(disk.modelData.free) + " free of " + panel.size(disk.modelData.size) }
        }
    }
}
