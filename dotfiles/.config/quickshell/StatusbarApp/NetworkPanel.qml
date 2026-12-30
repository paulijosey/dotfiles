import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.CustomTheme

// Network controls: Wi-Fi switch, cable, Wi-Fi networks in range and VPNs.
// Clicking an entry connects or disconnects it. Wi-Fi passwords are asked for by
// nm-applet.
ColumnLayout {
    id: panel

    readonly property int maxNetworks: 6
    readonly property var wiredDevices: Networking.devices.values.filter(d => d.type === DeviceType.Wired)
    readonly property var wifiDevices: Networking.devices.values.filter(d => d.type === DeviceType.Wifi)
    readonly property var wifiNetworks: wifiDevices
        .reduce((all, d) => all.concat([...d.networks.values]), [])
        .filter(n => n.name !== "")
        // By signal bars rather than exact strength, so the entries don't keep moving.
        .sort((a, b) => b.connected - a.connected || b.known - a.known
            || bars(b) - bars(a) || a.name.localeCompare(b.name))
        .slice(0, maxNetworks)
    property var vpns: []
    required property var wifiIcon

    readonly property string warning: {
        switch (Networking.connectivity) {
        case NetworkConnectivity.Portal: return "sign-in needed"
        case NetworkConnectivity.Limited:
        case NetworkConnectivity.None: return "no internet"
        default: return ""
        }
    }

    width: 320
    spacing: 4

    function bars(network: var): int {
        return Math.ceil(network.signalStrength * 3)
    }

    function stateText(state: int): string {
        switch (state) {
        case ConnectionState.Connecting: return "connecting…"
        case ConnectionState.Connected: return "connected"
        case ConnectionState.Disconnecting: return "disconnecting…"
        default: return ""
        }
    }

    // Look for networks while the panel is open.
    Instantiator {
        model: panel.wifiDevices
        delegate: Binding {
            required property var modelData
            target: modelData
            property: "scannerEnabled"
            value: true
        }
    }

    // Quickshell does not cover VPNs.
    Process {
        id: vpnList
        command: ["nmcli", "-t", "-e", "no", "-f", "UUID,TYPE,STATE,NAME", "connection", "show"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: panel.vpns = this.text.trim().split("\n")
                .map(line => line.split(":"))
                .filter(field => field[1] === "vpn" || field[1] === "wireguard")
                .map(field => ({ uuid: field[0], state: field[2], name: field.slice(3).join(":") }))
        }
    }

    Process {
        id: vpnSwitch
        function set(uuid: string, up: bool): void {
            command = ["nmcli", "connection", up ? "up" : "down", "uuid", uuid]
            running = true
        }
        onExited: vpnList.running = true
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: vpnList.running = true
    }

    component Label: Text {
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 13
        textFormat: Text.PlainText
    }

    component Section: Label {
        Layout.topMargin: 8
        font.pixelSize: 12
        opacity: 0.7
    }

    // One connection. The status turns into what a click does while hovered.
    component Entry: Rectangle {
        id: entry
        property string icon: ""
        property string name: ""
        property string status: ""
        property string action: ""
        property bool on: false
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 32
        radius: 7
        color: mouse.containsMouse ? Theme.primary : "transparent"
        readonly property color contentColor: mouse.containsMouse ? Theme.background : Theme.primary

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 10
            opacity: entry.on || mouse.containsMouse ? 1 : 0.7

            Image {
                source: "../shared/icons/" + entry.icon + ".svg"
                sourceSize.width: 16
                sourceSize.height: 16
                layer.enabled: true
                layer.effect: MultiEffect {
                    colorization: 1.0
                    colorizationColor: entry.contentColor
                }
            }
            Label {
                text: entry.name
                color: entry.contentColor
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Label {
                text: mouse.containsMouse ? entry.action : entry.status
                color: entry.contentColor
                font.pixelSize: 12
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            enabled: entry.action !== ""
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: entry.clicked()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Label {
            text: "Network"
            font.pixelSize: 15
        }
        Label {
            text: panel.warning
            color: Theme.error
            font.pixelSize: 12
            Layout.fillWidth: true
        }
        Label {
            visible: panel.wifiDevices.length > 0
            text: "Wi-Fi"
        }
        Rectangle {
            visible: panel.wifiDevices.length > 0
            enabled: Networking.wifiHardwareEnabled
            opacity: enabled ? 1 : 0.5
            implicitWidth: 38
            implicitHeight: 20
            radius: 10
            color: Networking.wifiEnabled ? Theme.primary : "transparent"
            border.width: 1
            border.color: Theme.primary

            Rectangle {
                width: 14
                height: 14
                radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: Networking.wifiEnabled ? parent.width - width - 3 : 3
                color: Networking.wifiEnabled ? Theme.background : Theme.primary
                Behavior on x { NumberAnimation { duration: 150 } }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
            }
        }
    }

    Repeater {
        model: panel.wiredDevices
        delegate: Entry {
            required property var modelData
            icon: "ethernet"
            name: panel.wiredDevices.length > 1 ? "Ethernet " + modelData.name : "Ethernet"
            on: modelData.connected
            status: !modelData.hasLink ? "no cable" : panel.stateText(modelData.state) || "off"
            action: !modelData.hasLink ? "" : on ? "disconnect" : modelData.network ? "connect" : ""
            onClicked: on ? modelData.disconnect() : modelData.network.connect()
        }
    }

    Section {
        visible: panel.wifiNetworks.length > 0
        text: "Wi-Fi networks"
    }

    Repeater {
        model: ScriptModel { values: panel.wifiNetworks }
        delegate: Entry {
            id: wifiEntry
            required property var modelData
            property bool failed: false
            icon: panel.wifiIcon(modelData.signalStrength)
            name: modelData.name
            on: modelData.connected
            status: panel.stateText(modelData.state) || (failed ? "failed" : modelData.known ? "saved"
                : modelData.security === WifiSecurityType.Open ? "open" : "")
            action: on ? "disconnect" : "connect"
            onClicked: {
                failed = false
                on ? modelData.disconnect() : modelData.connect()
            }
            Connections {
                target: wifiEntry.modelData
                function onConnectionFailed(): void { wifiEntry.failed = true }
            }
        }
    }

    Section {
        visible: panel.vpns.length > 0
        text: "VPN"
    }

    Repeater {
        model: panel.vpns
        delegate: Entry {
            required property var modelData
            icon: "lock"
            name: modelData.name
            on: modelData.state === "activated"
            status: on ? "connected" : modelData.state === "activating" ? "connecting…" : "off"
            action: vpnSwitch.running ? "" : on ? "disconnect" : "connect"
            onClicked: vpnSwitch.set(modelData.uuid, !on)
        }
    }

    PanelButton {
        Layout.topMargin: 8
        text: "Advanced settings"
        onClicked: Quickshell.execDetached(["nm-connection-editor"])
    }
}
