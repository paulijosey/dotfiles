import QtQuick

// Shows the number of new messages in Signal and Slack, or a dot when there are
// only unread Slack channels. Clicking it opens the overview (MessagesPanel).
StatButton {
    id: module

    readonly property Component panel: MessagesPanel {
        onOpened: module.clicked()
    }

    iconSrc: Messengers.count === 0 && Messengers.other
        ? "../shared/icons/message-dot.svg"
        : "../shared/icons/message.svg"
    text: Messengers.count > 0 ? Messengers.count : ""
}
