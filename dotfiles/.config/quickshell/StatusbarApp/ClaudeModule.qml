import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.CustomTheme

// Shows how much of the Claude 5-hour and weekly limits is used. Clicking it
// opens the details (ClaudePanel). Hidden when Claude Code is not installed.
Rectangle {
    id: claude

    signal toggleRequested()

    readonly property Component panel: ClaudePanel {}

    readonly property bool collapsed: !ClaudeUsage.installed
    // Set by the keyboard navigation in StatusbarWindow.
    property bool focused: false

    function activate(): void {
        toggleRequested()
    }

    readonly property bool active: mouseArea.containsMouse || claude.focused
    readonly property color contentColor: active
        ? Theme.background : ClaudeUsage.levelColor(ClaudeUsage.highest)

    visible: !collapsed
    implicitWidth: collapsed ? 0 : row.implicitWidth + 6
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
        opacity: ClaudeUsage.stale ? 0.5 : 1

        Image {
            Layout.alignment: Qt.AlignVCenter
            source: "../shared/icons/bot.svg"
            sourceSize.width: 18
            sourceSize.height: 18
            width: 18
            height: 18
            fillMode: Image.PreserveAspectFit
            layer.enabled: true
            layer.effect: MultiEffect {
                colorization: 1.0
                colorizationColor: claude.contentColor
                Behavior on colorizationColor {
                    ColorAnimation { duration: 500; easing.type: Easing.OutQuint }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: ClaudeUsage.percentOf("session") + " · " + ClaudeUsage.percentOf("weekly_all")
            color: claude.contentColor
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
        onClicked: claude.activate()
    }
}
