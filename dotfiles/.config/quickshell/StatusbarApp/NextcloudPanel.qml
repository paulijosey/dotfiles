import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// The synced Nextcloud folders with their state, and a button to sync them now.
// The data comes from the nextcloud-folders script, read while the panel is open.
ColumnLayout {
    id: panel

    signal openRequested()

    property var folders: []
    property bool loaded: false
    readonly property bool syncing: syncProc.running || folders.some(f => f.state === "syncing")

    readonly property string script: Quickshell.env("HOME") + "/.config/ml4w/scripts/nextcloud-folders"

    width: 320
    spacing: 10

    function update(output: string): void {
        try {
            folders = JSON.parse(output)
        } catch (e) {
            folders = []
        }
        loaded = true
    }

    function stateText(folder: var): string {
        if (folder.text !== "" || !folder.synced_at)
            return folder.text
        let time = new Date(folder.synced_at * 1000)
        let today = time.toDateString() === new Date().toDateString()
        return "synced " + Qt.formatDateTime(time, today ? "HH:mm" : "ddd d MMM, HH:mm")
    }

    Process {
        id: statusProc
        command: [panel.script]
        running: true
        stdout: StdioCollector { onStreamFinished: panel.update(this.text) }
    }

    Process {
        id: syncProc
        command: [panel.script, "sync"]
        stdout: StdioCollector { onStreamFinished: panel.update(this.text) }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: if (!syncProc.running) statusProc.running = true
    }

    component Label: Text {
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 13
        textFormat: Text.PlainText
    }

    component TextButton: Rectangle {
        id: button
        property string text: ""
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 32
        radius: 8
        color: mouse.containsMouse ? Theme.primary : "transparent"
        border.width: 1
        border.color: Theme.primary
        opacity: enabled ? 1 : 0.5

        Label {
            anchors.centerIn: parent
            text: button.text
            color: mouse.containsMouse ? Theme.background : Theme.primary
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    Label {
        text: "Nextcloud"
        font.pixelSize: 15
    }

    Label {
        visible: panel.loaded && panel.folders.length === 0
        text: "No synced folders found"
        opacity: 0.7
    }

    Repeater {
        model: panel.folders
        delegate: RowLayout {
            id: row
            required property var modelData
            readonly property bool failed: modelData.state === "error"
            Layout.fillWidth: true
            spacing: 12

            Label {
                text: row.modelData.name
                elide: Text.ElideMiddle
                Layout.fillWidth: true
                Layout.minimumWidth: 120
            }
            Label {
                text: panel.stateText(row.modelData)
                color: row.failed ? Theme.error : Theme.primary
                font.pixelSize: 12
                opacity: row.failed ? 1 : 0.7
                elide: Text.ElideRight
                Layout.maximumWidth: 180
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 4
        spacing: 10

        TextButton {
            text: panel.syncing ? "Syncing…" : "Sync now"
            enabled: !panel.syncing && panel.folders.some(f => f.state !== "paused")
            onClicked: syncProc.running = true
        }
        TextButton {
            text: "Open Nextcloud"
            onClicked: panel.openRequested()
        }
    }
}
