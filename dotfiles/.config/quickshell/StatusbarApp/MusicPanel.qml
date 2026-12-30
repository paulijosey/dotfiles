import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.CustomTheme

// The current song with its cover and playback buttons. Clicking the cover
// brings up the player's window.
RowLayout {
    id: panel

    property MprisPlayer player: null
    readonly property bool hasTrack: player !== null && player.trackTitle !== ""

    width: 340
    spacing: 14

    component Label: Text {
        Layout.fillWidth: true
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 13
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    ClippingRectangle {
        implicitWidth: 110
        implicitHeight: 110
        radius: 8
        color: Theme.surface_container_highest

        // Shown until the cover is loaded, or when there is none.
        Image {
            anchors.centerIn: parent
            source: "../shared/icons/music.svg"
            sourceSize.width: 36
            sourceSize.height: 36
            visible: cover.status !== Image.Ready
            layer.enabled: true
            layer.effect: MultiEffect {
                colorization: 1.0
                colorizationColor: Theme.primary
            }
        }

        Image {
            id: cover
            anchors.fill: parent
            source: panel.hasTrack ? panel.player.trackArtUrl : ""
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            mipmap: true
        }

        MouseArea {
            anchors.fill: parent
            enabled: panel.player !== null && panel.player.canRaise
            cursorShape: Qt.PointingHandCursor
            onClicked: panel.player.raise()
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 3

        Label {
            text: panel.hasTrack ? panel.player.trackTitle : "Nothing playing"
            font.pixelSize: 15
        }
        Label {
            visible: text !== ""
            text: panel.hasTrack ? panel.player.trackArtist : ""
        }
        Label {
            visible: text !== ""
            text: panel.hasTrack ? panel.player.trackAlbum : ""
            font.pixelSize: 12
            opacity: 0.7
        }

        RowLayout {
            Layout.topMargin: 6
            spacing: 10

            BarButton {
                iconSrc: "../shared/icons/skip-back.svg"
                enabled: panel.player !== null && panel.player.canGoPrevious
                opacity: enabled ? 1 : 0.4
                onClicked: panel.player.previous()
            }
            BarButton {
                iconSrc: panel.player !== null && panel.player.isPlaying
                    ? "../shared/icons/pause.svg" : "../shared/icons/play.svg"
                enabled: panel.player !== null && panel.player.canTogglePlaying
                opacity: enabled ? 1 : 0.4
                onClicked: panel.player.togglePlaying()
            }
            BarButton {
                iconSrc: "../shared/icons/skip-forward.svg"
                enabled: panel.player !== null && panel.player.canGoNext
                opacity: enabled ? 1 : 0.4
                onClicked: panel.player.next()
            }
        }
    }
}
