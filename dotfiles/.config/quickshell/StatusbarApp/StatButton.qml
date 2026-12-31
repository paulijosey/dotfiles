import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.CustomTheme

// Icon with a short text whose color follows a usage percentage.
Rectangle {
    id: button

    property string iconSrc: ""
    property string text: ""
    property int percent: 0
    // Greys out the content, for values that are out of date.
    property bool stale: false
    signal clicked()

    // Set by the keyboard navigation in StatusbarWindow.
    property bool focused: false

    function activate(): void {
        clicked()
    }

    readonly property bool active: mouseArea.containsMouse || button.focused
    readonly property color contentColor: active
        ? Theme.background : Theme.levelColor(percent)

    implicitWidth: Math.max(30, row.implicitWidth + 6)
    implicitHeight: 30
    radius: 15
    color: active ? Theme.primary : "transparent"

    Behavior on color {
        ColorAnimation { duration: 500; easing.type: Easing.OutQuint }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4
        opacity: button.stale ? 0.5 : 1

        Image {
            Layout.alignment: Qt.AlignVCenter
            source: button.iconSrc
            sourceSize.width: 18
            sourceSize.height: 18
            width: 18
            height: 18
            fillMode: Image.PreserveAspectFit
            layer.enabled: true
            layer.effect: MultiEffect {
                colorization: 1.0
                colorizationColor: button.contentColor
                Behavior on colorizationColor {
                    ColorAnimation { duration: 500; easing.type: Easing.OutQuint }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            visible: text !== ""
            text: button.text
            color: button.contentColor
            font.family: Theme.fontFamily
            font.pixelSize: 14
            font.bold: true
            Behavior on color {
                ColorAnimation { duration: 500; easing.type: Easing.OutQuint }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.activate()
    }
}
