pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// Unread messages in Signal and Slack, as counted by the apps themselves.
Singleton {
    id: root

    readonly property Toplevel signalWindow: findWindow("signal")
    readonly property Toplevel slackWindow: findWindow("slack")

    // Slack keeps running without a window, but its file outlives it.
    property bool slackInBackground: false
    readonly property bool slackRunning: slackWindow !== null || slackInBackground
    property var slackUnreads: []

    // count: messages meant for the user, other: unread channel messages.
    readonly property var apps: [
        {
            name: "Signal", command: "signal-desktop", window: signalWindow,
            running: signalWindow !== null,
            // The title is "Signal (3)" with 3 unread messages.
            count: Number(signalWindow?.title.match(/\((\d+)\)$/)?.[1] ?? 0),
            other: false
        },
        {
            name: "Slack", command: "slack", window: slackWindow,
            running: slackRunning,
            count: slackRunning ? slackUnreads.reduce((sum, u) => sum + (u.unreadHighlights ?? 0), 0) : 0,
            other: slackRunning && slackUnreads.some(u => u.showBullet && u.unreads > (u.unreadHighlights ?? 0))
        }
    ]
    readonly property int count: apps.reduce((sum, app) => sum + app.count, 0)
    readonly property bool other: apps.some(app => app.other)

    function findWindow(appId: string): Toplevel {
        return ToplevelManager.toplevels.values.find(w => w.appId.toLowerCase() === appId) ?? null
    }

    function open(app: var): void {
        if (app.window)
            app.window.activate()
        else
            Quickshell.execDetached([app.command])
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/Slack/storage/root-state.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                let teams = JSON.parse(text()).webapp?.teams ?? {}
                root.slackUnreads = Object.values(teams).map(team => team.unreads ?? {})
            } catch (e) {
                // Half-written file: the next change brings the full one.
            }
        }
    }

    Process {
        id: slackCheck
        command: ["pgrep", "-x", "slack"]
        onExited: code => root.slackInBackground = code === 0
    }

    Timer {
        interval: 10000
        running: root.slackWindow === null
        repeat: true
        triggeredOnStart: true
        onTriggered: slackCheck.running = true
    }
}
