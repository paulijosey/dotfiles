pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

// The media player the bars of all displays show: the one that started playing
// last, and Feishin first while nothing has played yet.
Singleton {
    id: root

    // playerctld only mirrors the other players.
    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.endsWith("playerctld"))
    property MprisPlayer lastPlaying: null

    readonly property MprisPlayer current: {
        if (players.includes(lastPlaying) && lastPlaying.isPlaying)
            return lastPlaying
        return players.find(p => p.isPlaying)
            ?? (players.includes(lastPlaying) ? lastPlaying : null)
            ?? players.find(p => p.identity === "Feishin")
            ?? players[0] ?? null
    }

    Instantiator {
        model: ScriptModel { values: root.players }
        delegate: QtObject {
            required property MprisPlayer modelData
            readonly property bool playing: modelData.isPlaying
            onPlayingChanged: if (playing) root.lastPlaying = modelData
        }
    }
}
