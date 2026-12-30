import Quickshell
import Quickshell.Services.SystemTray
import QtQuick

// A themed button standing in for an application's tray icon. Right click opens
// the application's own tray menu.
BarButton {
    id: button

    // Start of the id the application gives its tray icon.
    property string trayId: ""
    readonly property SystemTrayItem trayItem:
        SystemTray.items.values.find(item => item.id.startsWith(trayId)) ?? null
    property bool menuOpen: false

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: if (button.trayItem && button.trayItem.hasMenu) menu.open()
    }

    QsMenuAnchor {
        id: menu
        menu: button.trayItem ? button.trayItem.menu : null
        anchor.item: button
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        onOpened: button.menuOpen = true
        onClosed: button.menuOpen = false
    }
}
