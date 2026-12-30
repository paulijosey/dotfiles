import QtQuick
import QtQuick.Layouts
import qs.CustomTheme

// Details below the Claude module: every limit with its reset time, and the
// tokens used on this machine. Drawn inside the statusbar window like the audio
// device menu, so it receives pointer input under the layer-shell mask.
Item {
    id: panel

    implicitWidth: 380
    implicitHeight: content.implicitHeight + 28

    component Label: Text {
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: 13
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.background
        radius: 10
        border.width: 1
        border.color: Theme.primary
    }

    // Swallow clicks on the card so they don't reach the window-wide dismiss area.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
    }

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Label {
                text: "Claude usage"
                font.pixelSize: 15
                Layout.fillWidth: true
            }
            Label {
                text: ClaudeUsage.ageText()
                font.pixelSize: 12
                opacity: 0.7
            }
            Label {
                text: "⟳"
                font.pixelSize: 17
                opacity: ClaudeUsage.refreshing ? 0.4 : 1
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ClaudeUsage.refresh()
                }
            }
        }

        Label {
            visible: ClaudeUsage.limits.length === 0
            text: "Limits unavailable"
            opacity: 0.7
        }

        Repeater {
            model: ClaudeUsage.limits
            delegate: ColumnLayout {
                id: limitRow
                required property var modelData
                Layout.fillWidth: true
                spacing: 5
                opacity: ClaudeUsage.stale ? 0.5 : 1

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: limitRow.modelData.label
                        Layout.fillWidth: true
                    }
                    Label {
                        text: limitRow.modelData.percent + "%"
                        color: ClaudeUsage.levelColor(limitRow.modelData.percent)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 6
                    radius: 3
                    color: Theme.surface_container_highest
                    Rectangle {
                        width: parent.width * Math.min(100, limitRow.modelData.percent) / 100
                        height: parent.height
                        radius: 3
                        color: ClaudeUsage.levelColor(limitRow.modelData.percent)
                    }
                }

                Label {
                    readonly property var resetsAt: limitRow.modelData.resets_at
                    visible: resetsAt !== null
                    text: resetsAt === null ? "" : "resets " + ClaudeUsage.clockTime(resetsAt)
                        + " (" + ClaudeUsage.timeUntil(resetsAt) + ")"
                    font.pixelSize: 12
                    opacity: 0.7
                }

                Label {
                    readonly property var fullAt: limitRow.modelData.full_at
                    visible: fullAt !== null
                    text: fullAt === null ? "" : "at this pace: full at " + ClaudeUsage.clockTime(fullAt)
                    color: ClaudeUsage.levelColor(70)
                    font.pixelSize: 12
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Theme.primary
            opacity: 0.3
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: ClaudeUsage.tokens !== null
            spacing: 5

            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: "Tokens on this laptop"
                    Layout.fillWidth: true
                }
                Label {
                    text: ClaudeUsage.tokens === null ? ""
                        : "today " + ClaudeUsage.tokenCount(ClaudeUsage.tokens.today)
                            + " · 7 days " + ClaudeUsage.tokenCount(ClaudeUsage.tokens.week)
                }
            }

            Repeater {
                model: ClaudeUsage.tokens === null ? [] : ClaudeUsage.tokens.projects
                delegate: RowLayout {
                    id: projectRow
                    required property var modelData
                    Layout.fillWidth: true
                    opacity: 0.7
                    Label {
                        text: projectRow.modelData.name
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Label {
                        text: projectRow.modelData.percent + "%"
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
