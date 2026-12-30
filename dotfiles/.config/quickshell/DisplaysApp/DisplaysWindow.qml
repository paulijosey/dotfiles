import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.CustomTheme
import qs.SidebarApp
import qs.StatusbarApp
import "arrange.js" as Arrange

// Arrange the connected displays and save them as a layout in
// ~/.config/hypr/displays.json. A layout is always tried first: the
// display-layout script goes back by itself unless it is told to save.
FloatingWindow {
    id: root

    visible: false
    title: "Displays"
    implicitWidth: 820
    implicitHeight: 640
    color: Theme.background

    property var displays: []
    property var layouts: ({})
    // The saved layout in use for the connected displays, or "".
    property string active: ""
    property int selected: 0
    readonly property var current: displays[selected] ?? null
    readonly property var target: Arrange.saveTarget(nameField.text.trim(), active, layouts,
        displays.map(d => d.description))
    readonly property bool trying: tryProc.running
    property int secondsLeft: 0
    property string message: ""

    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/display-layout"

    onVisibleChanged: {
        if (visible) {
            message = ""
            showProc.running = true
        } else if (trying) {
            answer("back")
        }
    }
    // Without this the window can't be shown again after Super+Q
    onClosed: visible = false

    function change(index: int, values: var): void {
        displays = displays.map((d, i) => i === index ? Object.assign({}, d, values) : d)
    }

    // Change something that affects the size of the selected display.
    function resize(values: var): void {
        change(selected, values)
        displays = Arrange.settle(displays, selected)
    }

    function show(off: bool, mirror: string): void {
        displays = Arrange.show(displays, selected, off, mirror)
    }

    function note(d: var): string {
        return d.off ? " (off)" : d.mirror !== "" ? " (mirrors " + (displays.findIndex(o => o.description === d.mirror) + 1) + ")" : ""
    }

    // Swap places with the display that has this number.
    function renumber(number: int): void {
        let list = displays.slice()
        let other = list[number]
        list[number] = list[selected]
        list[selected] = other
        displays = list
        selected = number
    }

    function tryLayout(): void {
        message = ""
        secondsLeft = 15
        tryProc.running = true
    }

    function answer(text: string): void {
        tryProc.write(text + "\n")
    }

    IpcHandler {
        target: "displays"
        function toggle(): void { root.visible = !root.visible }
        function open(): void { root.visible = true }
        function close(): void { root.visible = false }
    }

    Process {
        id: showProc
        command: [root.script, "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                let setup
                try {
                    setup = JSON.parse(this.text)
                } catch (e) {
                    root.message = "Could not read the displays. Is displays.json valid?"
                    return
                }
                let loaded = Arrange.load(setup.monitors, setup.layouts)
                root.layouts = setup.layouts
                root.active = loaded.name
                root.displays = loaded.displays
                root.selected = 0
                nameField.text = loaded.name
            }
        }
    }

    Process {
        id: tryProc
        property bool saved: false
        command: [root.script, "try"]
        stdinEnabled: true
        onStarted: {
            saved = false
            write(JSON.stringify(Arrange.output(nameField.text.trim(), root.target.replaces, root.displays)) + "\n")
        }
        stdout: SplitParser { onRead: data => { if (data === "saved") tryProc.saved = true } }
        stderr: StdioCollector { id: tryErrors }
        onExited: exitCode => {
            root.message = exitCode !== 0 ? "Not saved: " + tryErrors.text.trim().split("\n").pop()
                : saved ? "Saved" : "Went back to the previous setup"
            if (saved)
                showProc.running = true
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.trying
        onTriggered: root.secondsLeft = Math.max(0, root.secondsLeft - 1)
    }

    component Label: Text {
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 14
        textFormat: Text.PlainText
        verticalAlignment: Text.AlignVCenter
    }

    // Row of options, one of them chosen.
    component Choice: RowLayout {
        id: choice
        property var options: [] // [{ text, value }]
        property var value
        signal picked(value: var)
        spacing: 6

        Repeater {
            model: choice.options
            delegate: Rectangle {
                id: option
                required property var modelData
                readonly property bool chosen: modelData.value === choice.value
                implicitWidth: Math.max(36, optionText.implicitWidth + 20)
                implicitHeight: 32
                radius: 8
                color: chosen ? Theme.primary : "transparent"
                border.width: 1
                border.color: Theme.primary
                Label {
                    id: optionText
                    anchors.centerIn: parent
                    text: option.modelData.text
                    color: option.chosen ? Theme.background : Theme.primary
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (!option.chosen) choice.picked(option.modelData.value)
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 14

        // --- ARRANGEMENT ---
        Rectangle {
            id: canvas
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 10
            color: Theme.surface_container
            clip: true
            enabled: !root.trying

            // Desktop area shown, fitted into the canvas. Stays put during a drag.
            readonly property var bounds: {
                let r = root.displays.filter(d => !Arrange.hidden(d)).map(Arrange.rect)
                if (r.length === 0)
                    return { x: 0, y: 0, w: 1920, h: 1080 }
                let x = Math.min(...r.map(a => a.x)), y = Math.min(...r.map(a => a.y))
                return { x: x, y: y, w: Math.max(...r.map(a => a.x + a.w)) - x, h: Math.max(...r.map(a => a.y + a.h)) - y }
            }
            readonly property real zoom: Math.min((width - 100) / bounds.w, (height - 100) / bounds.h)
            readonly property real originX: (width - bounds.w * zoom) / 2 - bounds.x * zoom
            readonly property real originY: (height - bounds.h * zoom) / 2 - bounds.y * zoom

            Repeater {
                model: root.displays
                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property var area: Arrange.rect(modelData)
                    readonly property bool chosen: index === root.selected

                    visible: !Arrange.hidden(modelData)
                    x: canvas.originX + area.x * canvas.zoom
                    y: canvas.originY + area.y * canvas.zoom
                    z: dragArea.drag.active ? 1 : 0
                    width: area.w * canvas.zoom
                    height: area.h * canvas.zoom
                    radius: 6
                    color: chosen ? Theme.primary : Theme.surface_container_highest
                    border.width: 1
                    border.color: chosen ? Theme.background : Theme.primary

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 8
                        spacing: 0
                        Label {
                            text: tile.index + 1
                            font.pixelSize: 24
                            color: tile.chosen ? Theme.background : Theme.primary
                            Layout.alignment: Qt.AlignHCenter
                        }
                        Label {
                            text: tile.modelData.label
                            font.pixelSize: 12
                            color: tile.chosen ? Theme.background : Theme.primary
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            Layout.fillWidth: true
                        }
                    }

                    MouseArea {
                        id: dragArea
                        anchors.fill: parent
                        cursorShape: Qt.SizeAllCursor
                        drag.target: tile
                        drag.threshold: 4
                        onClicked: root.selected = tile.index
                        onReleased: {
                            if (!dragArea.drag.active)
                                return
                            let index = tile.index
                            let list = root.displays.map((d, i) => i !== index ? d : Object.assign({}, d, {
                                x: Math.round((tile.x - canvas.originX) / canvas.zoom),
                                y: Math.round((tile.y - canvas.originY) / canvas.zoom)
                            }))
                            root.selected = index
                            // Changing the list rebuilds the tiles, so not from within one's handler
                            Qt.callLater(() => root.displays = Arrange.settle(Arrange.dock(list, index), index))
                        }
                    }
                }
            }
        }

        // --- SELECTED DISPLAY ---
        Choice {
            Layout.alignment: Qt.AlignHCenter
            enabled: !root.trying
            options: root.displays.map((d, i) => ({ text: (i + 1) + "  " + d.label + root.note(d), value: i }))
            value: root.selected
            onPicked: value => root.selected = value
        }

        GridLayout {
            columns: 4
            columnSpacing: 14
            rowSpacing: 10
            enabled: !root.trying && root.current !== null
            opacity: enabled ? 1 : 0.5

            Label { text: "Number" }
            Choice {
                Layout.fillWidth: true
                options: root.displays.map((d, i) => ({ text: String(i + 1), value: i }))
                value: root.selected
                onPicked: value => root.renumber(value)
            }
            Label { text: "Mode" }
            DeviceSelector {
                Layout.preferredWidth: 230
                devices: (root.current?.modes ?? []).map(m => ({ name: m, desc: m.replace("@", "  @  ") + " Hz" }))
                current: root.current?.mode ?? ""
                onPicked: mode => {
                    let scale = root.current.scale
                    root.resize({ mode: mode, scale: Arrange.scales(mode).includes(scale) ? scale : 1 })
                }
            }

            Label { text: "Rotation" }
            Choice {
                Layout.fillWidth: true
                options: [0, 90, 180, 270].map(r => ({ text: r + "°", value: r }))
                value: root.current?.rotation ?? 0
                onPicked: value => root.resize({ rotation: value })
            }
            Label { text: "Scale" }
            DeviceSelector {
                Layout.preferredWidth: 230
                devices: root.current ? Arrange.scales(root.current.mode).map(s => ({ name: String(s), desc: Math.round(s * 100) + " %" })) : []
                current: String(root.current?.scale ?? 1)
                onPicked: scale => root.resize({ scale: Number(scale) })
            }

            Label { text: "Display" }
            Choice {
                Layout.fillWidth: true
                // The last lit display can't be turned off
                enabled: root.current !== null && (Arrange.hidden(root.current) || root.displays.filter(d => !Arrange.hidden(d)).length > 1)
                opacity: enabled ? 1 : 0.5
                options: [{ text: "On", value: false }, { text: "Off", value: true }]
                value: root.current?.off ?? false
                onPicked: value => root.show(value, "")
            }
            Label { text: "After standby" }
            Choice {
                options: [{ text: "Normal", value: false }, { text: "Restart display", value: true }]
                value: root.current?.recover ?? false
                onPicked: value => root.change(root.selected, { recover: value })
            }

            Label { text: "Mirror" }
            Choice {
                Layout.columnSpan: 3
                options: [{ text: "None", value: "" }].concat(root.displays
                    .map((d, i) => ({ text: (i + 1) + "  " + d.label, value: d.description, display: d }))
                    .filter((o, i) => i !== root.selected && !Arrange.hidden(o.display)))
                value: root.current?.mirror ?? ""
                onPicked: value => root.show(value === "" && root.current.off, value)
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.primary
            opacity: 0.3
        }

        // --- SAVE ---
        RowLayout {
            spacing: 12

            Label { text: "Layout name" }
            TextField {
                id: nameField
                Layout.preferredWidth: 180
                enabled: !root.trying
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 14
                maximumLength: 40
                background: Rectangle {
                    implicitHeight: 32
                    radius: 8
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.primary
                }
            }
            Label {
                Layout.fillWidth: true
                text: root.trying ? "Keep this setup? Going back in " + root.secondsLeft + " s"
                    : root.message !== "" ? root.message : root.target.error ?? root.target.note
                font.pixelSize: 13
                opacity: root.trying ? 1 : 0.7
                wrapMode: Text.Wrap
            }
            PanelButton {
                visible: !root.trying
                enabled: !root.target.error && root.displays.length > 0
                Layout.fillWidth: false
                Layout.preferredWidth: 110
                text: "Try"
                onClicked: root.tryLayout()
            }
            PanelButton {
                visible: root.trying
                Layout.fillWidth: false
                Layout.preferredWidth: 110
                text: "Save"
                onClicked: root.answer("save")
            }
            // In the place of "Try", so that a double click there doesn't save
            PanelButton {
                visible: root.trying
                Layout.fillWidth: false
                Layout.preferredWidth: 110
                text: "Go back"
                onClicked: root.answer("back")
            }
        }
    }
}
