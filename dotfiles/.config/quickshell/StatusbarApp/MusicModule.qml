import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import QtQuick

// Left click opens the current song or video with playback buttons (MusicPanel),
// whatever player it runs in. Also stands in for Feishin's tray icon: right click
// opens its tray menu. Hidden while there is no player.
BarButton {
    id: music

    readonly property MprisPlayer player: MusicPlayer.current
    readonly property SystemTrayItem trayItem:
        SystemTray.items.values.find(item => item.id.startsWith("feishin")) ?? null

    readonly property bool collapsed: player === null && trayItem === null
    property bool menuOpen: false

    readonly property Component panel: MusicPanel { player: music.player }

    visible: !collapsed
    iconSrc: "../shared/icons/music.svg"

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: if (music.trayItem && music.trayItem.hasMenu) menu.open()
    }

    QsMenuAnchor {
        id: menu
        menu: music.trayItem ? music.trayItem.menu : null
        anchor.item: music
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        onOpened: music.menuOpen = true
        onClosed: music.menuOpen = false
    }
}
