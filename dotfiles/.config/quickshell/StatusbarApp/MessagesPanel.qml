import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// The messengers with their unread messages. Clicking one shows its window.
ColumnLayout {
    id: panel

    signal opened()

    width: 280
    spacing: 6

    function stateText(app: var): string {
        if (!app.running)
            return "not running"
        if (app.count > 0)
            return app.count + " new" + (app.other ? ", other unread" : "")
        return app.other ? "unread channels" : "nothing new"
    }

    component Label: Text {
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 13
        textFormat: Text.PlainText
    }

    Label {
        text: "Messages"
        font.pixelSize: 15
    }

    Repeater {
        model: Messengers.apps
        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property color textColor: mouse.containsMouse ? Theme.background : Theme.primary

            Layout.fillWidth: true
            implicitHeight: 32
            radius: 8
            color: mouse.containsMouse ? Theme.primary : "transparent"
            border.width: 1
            border.color: Theme.primary

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10

                Label {
                    text: row.modelData.name
                    color: row.textColor
                    Layout.fillWidth: true
                }
                Label {
                    text: panel.stateText(row.modelData)
                    color: row.textColor
                    font.pixelSize: 12
                    font.bold: row.modelData.count > 0
                    opacity: row.modelData.count > 0 ? 1 : 0.7
                }
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Messengers.open(row.modelData)
                    panel.opened()
                }
            }
        }
    }
}
