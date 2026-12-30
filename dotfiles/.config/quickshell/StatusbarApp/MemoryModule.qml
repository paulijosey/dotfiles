import Quickshell.Io
import QtQuick

// Shows how much memory is in use. Clicking it opens the details together with
// the disk usage (MemoryPanel).
StatButton {
    id: module

    // Values of /proc/meminfo in KiB.
    property var info: ({})
    // Memory that programs can still get, so caches do not count as used.
    readonly property real total: info.MemTotal ?? 0
    readonly property real used: total - (info.MemAvailable ?? 0)
    readonly property real swapTotal: info.SwapTotal ?? 0
    readonly property real swapUsed: swapTotal - (info.SwapFree ?? 0)

    readonly property Component panel: MemoryPanel { memory: module }

    iconSrc: "../shared/icons/memory.svg"
    text: percent + "%"
    percent: total > 0 ? Math.round(used * 100 / total) : 0

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            let values = {}
            for (let line of text().split("\n")) {
                let match = line.match(/^(\w+):\s+(\d+)/)
                if (match)
                    values[match[1]] = Number(match[2])
            }
            module.info = values
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: meminfo.reload()
    }
}
