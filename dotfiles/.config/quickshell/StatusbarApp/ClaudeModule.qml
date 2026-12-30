import QtQuick

// Shows how much of the Claude 5-hour and weekly limits is used. Clicking it
// opens the details (ClaudePanel). Hidden when Claude Code is not installed.
StatButton {
    readonly property bool collapsed: !ClaudeUsage.installed
    readonly property Component panel: ClaudePanel {}

    visible: !collapsed
    iconSrc: "../shared/icons/bot.svg"
    text: ClaudeUsage.percentOf("session") + " · " + ClaudeUsage.percentOf("weekly_all")
    percent: ClaudeUsage.highest
    stale: ClaudeUsage.stale
}
