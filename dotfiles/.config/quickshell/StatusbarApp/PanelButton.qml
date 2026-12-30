import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// Outlined text button for the panels below the bar.
Rectangle {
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

    Text {
        anchors.centerIn: parent
        text: button.text
        color: mouse.containsMouse ? Theme.background : Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 13
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
