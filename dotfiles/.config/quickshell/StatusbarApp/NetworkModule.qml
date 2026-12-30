import Quickshell.Networking
import QtQuick
import QtQuick.Effects
import qs.CustomTheme

// Shows the cable or Wi-Fi connection with its signal strength, and a small lock
// while a VPN is up. Left click opens the controls (NetworkPanel). Stands in for
// the tray icon of nm-applet, which still asks for Wi-Fi passwords.
TrayButton {
    id: network

    readonly property var devices: Networking.devices.values
    readonly property bool wired: devices.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property var wifi: devices.filter(d => d.type === DeviceType.Wifi)
        .map(d => d.networks.values.find(n => n.connected)).find(n => n) ?? null
    // nm-applet names its icon "nm-signal-75-secure" while a VPN is up.
    readonly property bool vpn: trayItem !== null && trayItem.icon.includes("secure")

    readonly property bool collapsed: devices.length === 0
    readonly property Component panel: NetworkPanel { wifiIcon: network.wifiIcon }

    function wifiIcon(strength: real): string {
        return strength > 0.66 ? "wifi" : strength > 0.33 ? "wifi-high" : "wifi-low"
    }

    visible: !collapsed
    trayId: "nm-applet"
    iconSrc: "../shared/icons/" + (wired ? "ethernet"
        : wifi ? wifiIcon(wifi.signalStrength)
        : Networking.wifiEnabled ? "wifi-zero" : "wifi-off") + ".svg"

    Image {
        visible: network.vpn
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 3
        source: "../shared/icons/lock.svg"
        sourceSize.width: 10
        sourceSize.height: 10
        layer.enabled: true
        layer.effect: MultiEffect {
            colorization: 1.0
            colorizationColor: network.active ? Theme.background : Theme.primary
        }
    }
}
