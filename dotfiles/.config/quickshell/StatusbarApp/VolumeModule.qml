import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.CustomTheme

// Shows the default output's volume next to a speaker icon, or with input set
// the default microphone's level next to a microphone icon.
//   • left click / Return   → choose the default device (or "More Settings"
//                             → volume.settingsCommand, pavucontrol by default)
//   • right click           → mute (volume 0); right click again restores it
//   • mouse wheel (hovered)  → raise/lower the volume in 5% steps
//   • Up / Down arrows (keyboard-focused) → raise/lower the volume
// Volume and mute come from the Pipewire service; PwObjectTracker keeps the
// device's audio properties bound while this module is alive.
Rectangle {
    id: volume

    // True for the microphone, false for the speakers/headphones.
    property bool input: false
    // The system default device.
    readonly property PwNode device: input ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink
    // The device's audio binding is only valid once the node is ready and is an
    // audio node; guard every access against it being null.
    readonly property bool ready: device !== null && device.ready && device.audio !== null
    // Current volume as a 0.0–1.0 fraction and its rounded percentage.
    readonly property real level: ready ? device.audio.volume : 0
    readonly property bool muted: ready ? device.audio.muted : false
    readonly property int percent: muted ? 0 : Math.round(level * 100)

    // How much one wheel notch / arrow press changes the volume.
    readonly property real stepSize: 0.05

    // Set by the keyboard navigation in StatusbarWindow.
    property bool focused: false
    property bool deviceMenuOpen: false
    // Shell command behind the device menu's "More Settings" entry
    // (volume.settingsCommand); empty hides the entry.
    property string settingsCommand: "pavucontrol"

    // Keep the device's audio (volume/muted) properties live and writable.
    PwObjectTracker { objects: device !== null ? [device] : [] }

    // Set the volume to an absolute fraction, unmuting first so a scroll/arrow
    // while muted brings the sound back.
    function setVolume(v: real): void {
        if (!ready)
            return
        device.audio.muted = false
        device.audio.volume = Math.max(0, Math.min(1, v))
    }

    // Raise (dir > 0) or lower (dir < 0) the volume by one step. Called by the
    // mouse wheel and by the Up/Down keys when this module is keyboard-focused.
    function step(dir: int): void {
        setVolume(level + dir * stepSize)
    }

    // Right click: toggle mute. Pipewire keeps the volume value while muted, so
    // un-muting restores exactly the level from before.
    function toggleMute(): void {
        if (ready)
            device.audio.muted = !device.audio.muted
    }

    // Select this device as default. Playing streams are moved to a new output;
    // recording ones follow the default microphone by themselves.
    function selectDevice(node): void {
        if (node === null || node.name === "")
            return
        deviceMenuOpen = false
        if (input) {
            Pipewire.preferredDefaultAudioSource = node
            return
        }
        Pipewire.preferredDefaultAudioSink = node
        // WirePlumber changes the default for new streams. Move existing streams
        // too, so every app follows the output selected here immediately.
        Quickshell.execDetached([
            "bash", "-c",
            'pactl set-default-sink "$1" && pactl list short sink-inputs | cut -f1 | while read id; do pactl move-sink-input "$id" "$1"; done',
            "quickshell-audio-output", node.name
        ])
    }

    // Left click / keyboard Return: show the available devices.
    function activate(): void {
        deviceMenuOpen = !deviceMenuOpen
    }

    // "More Settings" in the device menu: open the configured audio control app.
    function openSettings(): void {
        if (settingsCommand !== "")
            Quickshell.execDetached(["bash", "-c", settingsCommand])
        deviceMenuOpen = false
    }

    function closeDeviceMenu(): void {
        deviceMenuOpen = false
    }

    readonly property bool active: mouseArea.containsMouse || volume.focused

    implicitWidth: row.implicitWidth + 6
    implicitHeight: 30
    radius: 15

    // Same accent-filled highlight as the other modules on hover/selection.
    color: active ? Theme.primary : "transparent"

    // Fade the accent circle in/out like BarButton does.
    Behavior on color {
        ColorAnimation { duration: 500; easing.type: Easing.OutQuint }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Image {
            Layout.alignment: Qt.AlignVCenter
            source: "../shared/icons/" + (volume.input ? "mic" : "volume")
                + (volume.percent <= 0 ? "-muted.svg" : ".svg")
            sourceSize.width: 18
            sourceSize.height: 18
            width: 18
            height: 18
            fillMode: Image.PreserveAspectFit
            layer.enabled: true
            layer.effect: MultiEffect {
                colorization: 1.0
                colorizationColor: volume.active ? Theme.background : Theme.primary
                Behavior on colorizationColor {
                    ColorAnimation { duration: 500; easing.type: Easing.OutQuint }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: volume.percent + "%"
            color: volume.active ? Theme.background : Theme.primary
            font.family: Theme.fontFamily
            font.pixelSize: 14
            font.bold: true
            Behavior on color {
                ColorAnimation { duration: 500; easing.type: Easing.OutQuint }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                volume.toggleMute()
            else
                volume.activate()
        }
        onWheel: wheel => volume.step(wheel.angleDelta.y > 0 ? 1 : -1)
    }

}
