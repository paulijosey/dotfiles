import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// Label, percentage and bar for the panels below the bar. Details can be added
// as children and appear underneath.
ColumnLayout {
    id: usageBar

    property string label: ""
    property int percent: 0

    Layout.fillWidth: true
    spacing: 5

    component Label: Text {
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 13
        textFormat: Text.PlainText
    }

    RowLayout {
        Layout.fillWidth: true
        Label {
            text: usageBar.label
            elide: Text.ElideMiddle
            Layout.fillWidth: true
        }
        Label {
            text: usageBar.percent + "%"
            color: Theme.levelColor(usageBar.percent)
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 6
        radius: 3
        color: Theme.surface_container_highest
        Rectangle {
            width: parent.width * Math.min(100, usageBar.percent) / 100
            height: parent.height
            radius: 3
            color: Theme.levelColor(usageBar.percent)
        }
    }
}
