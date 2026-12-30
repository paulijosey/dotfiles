import Quickshell.Services.Mpris
import QtQuick

// Left click opens the current song or video with playback buttons (MusicPanel),
// whatever player it runs in. Also stands in for Feishin's tray icon. Hidden
// while there is no player.
TrayButton {
    id: music

    readonly property MprisPlayer player: MusicPlayer.current
    readonly property bool collapsed: player === null && trayItem === null
    readonly property Component panel: MusicPanel { player: music.player }

    visible: !collapsed
    trayId: "feishin"
    iconSrc: "../shared/icons/music.svg"
}
