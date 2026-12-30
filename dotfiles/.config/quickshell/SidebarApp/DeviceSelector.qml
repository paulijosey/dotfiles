import QtQuick
import QtQuick.Controls
import qs.CustomTheme

// Dropdown, made for choosing a default audio device.
ComboBox {
    id: selector

    // The devices as [{ name, desc }] and the name of the selected one.
    property var devices: []
    property string current: ""
    // Only user picks trigger the switch, not changes to `current`.
    signal picked(name: string)

    function sync(): void {
        let idx = devices.findIndex(d => d.name === current)
        if (idx !== -1)
            currentIndex = idx
    }

    model: devices
    textRole: "desc"
    onModelChanged: sync()
    onCurrentChanged: sync()
    // Opening the popup for the first time clears the selection
    onCurrentIndexChanged: if (currentIndex === -1) Qt.callLater(sync)
    onActivated: index => picked(devices[index].name)

    contentItem: Text {
        leftPadding: 10
        rightPadding: selector.indicator.width + 8
        text: selector.displayText
        font.family: Theme.fontFamily
        font.pixelSize: 14
        color: Theme.primary
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: Text {
        x: selector.width - width - 12
        y: selector.topPadding + selector.availableHeight / 2 - height / 2
        text: "▼"
        color: Theme.primary
        font.pixelSize: 10
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
    }

    background: Rectangle {
        implicitWidth: 200
        implicitHeight: 36
        radius: 8
        color: selector.pressed ? Theme.primary : Theme.background
        border.color: Theme.primary
        border.width: 1
    }

    popup: Popup {
        y: selector.height + 4
        width: selector.width
        implicitHeight: Math.min(contentItem.implicitHeight + 2 * padding, 300)
        padding: 4

        background: Rectangle {
            color: Theme.background
            border.color: Theme.primary
            border.width: 1
            radius: 8
        }

        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: selector.delegateModel
            currentIndex: selector.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator {}

            delegate: ItemDelegate {
                width: ListView.view.width
                height: 36
                highlighted: selector.highlightedIndex === index

                contentItem: Text {
                    text: selector.textRole ? modelData[selector.textRole] : modelData
                    color: highlighted ? Theme.background : Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                    leftPadding: 10
                    rightPadding: 10
                }

                background: Rectangle {
                    color: highlighted ? Theme.primary : "transparent"
                    radius: 5
                }
            }
        }
    }
}
