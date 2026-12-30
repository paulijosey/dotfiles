pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.CustomTheme

// Claude plan limits and token use from the claude-usage script. One instance
// serves the bars of all displays, so the limits are requested only once.
Singleton {
    id: usage

    // Script output; an empty object when Claude Code is not installed.
    property var report: ({})
    readonly property bool installed: report.limits !== undefined
    readonly property var limits: report.limits || []
    readonly property var tokens: report.tokens || null
    readonly property bool stale: report.stale === true
    readonly property alias refreshing: proc.running
    property real now: Date.now() / 1000

    readonly property int highest: limits.reduce((max, limit) => Math.max(max, limit.percent), 0)

    function refresh(): void {
        proc.running = true
    }

    function percentOf(kind: string): string {
        let limit = limits.find(l => l.kind === kind)
        return limit ? limit.percent + "%" : "–"
    }

    function levelColor(percent: int): color {
        if (percent >= 90)
            return Theme.error
        if (percent >= 70)
            return Theme.isLight ? "#a34700" : "#ff8c42"
        return Theme.primary
    }

    // "in 2h 10m", "in 3d 4h"
    function timeUntil(time: real): string {
        let minutes = Math.max(0, Math.round((time - now) / 60))
        let hours = Math.floor(minutes / 60)
        if (hours >= 24)
            return "in " + Math.floor(hours / 24) + "d " + hours % 24 + "h"
        return "in " + (hours > 0 ? hours + "h " : "") + minutes % 60 + "m"
    }

    // "14:20" within a day, "Tue 08:00" beyond
    function clockTime(time: real): string {
        return Qt.formatDateTime(new Date(time * 1000), time - now < 86400 ? "HH:mm" : "ddd HH:mm")
    }

    function ageText(): string {
        if (refreshing)
            return "updating…"
        if (!report.fetched_at)
            return ""
        let minutes = Math.floor((now - report.fetched_at) / 60)
        if (minutes < 1)
            return "updated just now"
        return "updated " + (minutes < 120 ? minutes + " min" : Math.floor(minutes / 60) + " h") + " ago"
    }

    function tokenCount(count: real): string {
        if (count >= 1e6)
            return (count / 1e6).toFixed(1) + "M"
        return count >= 1e3 ? Math.round(count / 1e3) + "k" : String(count)
    }

    Process {
        id: proc
        command: [Quickshell.env("HOME") + "/.config/ml4w/scripts/claude-usage"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    usage.report = JSON.parse(this.text)
                } catch (e) {
                    console.warn("claude-usage: no valid output:", e)
                }
                usage.now = Date.now() / 1000
            }
        }
    }

    // Retry sooner after a failure, e.g. at login before the network is up.
    Timer {
        interval: usage.stale ? 60 * 1000 : 300 * 1000
        running: true
        repeat: true
        onTriggered: usage.refresh()
    }

    Timer {
        interval: 30 * 1000
        running: true
        repeat: true
        onTriggered: usage.now = Date.now() / 1000
    }
}
