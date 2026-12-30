import Quickshell
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.CustomTheme

// System tray (StatusNotifierItem hosts).
Rectangle {
    id: tray

    // Draws the chip (the rounded plate behind the icons). Supplied from
    // config.json.
    //
    // Tray icons are handed over by the applications themselves — either as a
    // themed icon name or as a raw pixmap over D-Bus — so the bar cannot
    // recolor them and no icon theme covers all of them. Most are drawn for a
    // dark panel and become unreadable once matugen flips the pill background
    // to a light palette. The chip restores the dark substrate they expect,
    // under every icon, whatever its source.
    property bool chip: true

    // Nextcloud's icon opens an overview below the bar instead of its window.
    signal nextcloudClicked()
    readonly property Component panel: NextcloudPanel {
        onOpenRequested: tray.shownItems.find(item => item.id === "Nextcloud")?.activate()
    }

    // Ids (their start) of icons that a module of the bar already stands in for.
    property var hiddenIds: []
    readonly property var shownItems: SystemTray.items.values.filter(item =>
        !hiddenIds.some(id => item.id.startsWith(id)))

    // Padding between the icon row and the chip edge. Held at the same value in
    // both palettes — the plate is only painted in light mode, but reserving
    // its space in dark mode too keeps the tray (and everything left of it in
    // the right area) from shifting when the theme flips. Kept at 0 when the
    // chip is off so the tray occupies the same space as any other module.
    readonly property real padH: chip ? 8 : 0
    readonly property real padV: chip ? 3 : 0

    // Collapse the slot when there are no tray items, so the right Repeater
    // hides this Loader and the RowLayout doesn't reserve spacing around an
    // empty, zero-width module (which otherwise leaves a doubled gap next to
    // its neighbours).
    readonly property bool collapsed: shownItems.length === 0

    // True while any tray context menu is open. The bar pins itself expanded
    // while this is set: the tray lives in the right area, which is only
    // visible/enabled when the pill is expanded, so without this the popup's
    // anchor item would vanish (pointer leaves the bar -> hover lost ->
    // collapse) and the menu would be dismissed the instant it opened.
    property int openMenuCount: 0
    readonly property bool menuOpen: openMenuCount > 0

    // Nextcloud names its icon after the sync state, which picks the themed one.
    readonly property var nextcloudIcons: ({
        "state-sync": "cloud-sync",
        "state-error": "cloud-alert",
        "state-warning": "cloud-alert",
        "state-offline": "cloud-off"
    })

    implicitWidth: items.implicitWidth + 2 * padH
    implicitHeight: items.implicitHeight + 2 * padV
    radius: height / 2

    // The plate is painted in the highlight color, and only in a light palette:
    // that is the one case where the icons need a dark substrate under them. A
    // dark palette already provides it, so the chip stays out of the way there
    // rather than boxing in icons that read fine as they are.
    color: (chip && Theme.isLight) ? Theme.primary : "transparent"

    Behavior on color {
        ColorAnimation { duration: 200 }
    }

    RowLayout {
        id: items
        anchors.centerIn: parent
        // Tighter than the 14px the bar uses between modules: the chip already
        // separates the tray from its neighbours visually.
        spacing: 8

        Repeater {
            // Keeps the other icons, and an open menu, when the list changes.
            model: ScriptModel { values: tray.shownItems }

            delegate: MouseArea {
                id: trayItem
                required property var modelData
                readonly property bool isNextcloud: modelData.id === "Nextcloud"
                readonly property string iconName: modelData.icon.split("/").pop()

                implicitWidth: 20
                implicitHeight: 20
                Layout.alignment: Qt.AlignVCenter
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton

                Image {
                    anchors.centerIn: parent
                    source: trayItem.isNextcloud
                        ? "../shared/icons/" + (tray.nextcloudIcons[trayItem.iconName] ?? "cloud") + ".svg"
                        : trayItem.modelData.icon
                    width: 18
                    height: 18
                    sourceSize.width: 18
                    sourceSize.height: 18
                    fillMode: Image.PreserveAspectFit
                    opacity: trayItem.isNextcloud && trayItem.iconName === "state-pause" ? 0.5 : 1
                    layer.enabled: trayItem.isNextcloud
                    layer.effect: MultiEffect {
                        colorization: 1.0
                        colorizationColor: tray.chip && Theme.isLight ? Theme.background
                            : trayItem.iconName === "state-error" ? Theme.error : Theme.primary
                    }
                }

                onClicked: (mouse) => {
                    if (mouse.button === Qt.LeftButton && isNextcloud) {
                        tray.nextcloudClicked()
                    } else if (mouse.button === Qt.LeftButton && !modelData.onlyMenu) {
                        modelData.activate()
                    } else if (modelData.hasMenu) {
                        trayMenu.open()
                    }
                }

                QsMenuAnchor {
                    id: trayMenu
                    menu: trayItem.modelData.menu
                    anchor.item: trayItem
                    anchor.edges: Edges.Bottom
                    anchor.gravity: Edges.Bottom

                    // Keep the bar expanded for as long as the menu is open so
                    // the anchor item (and this popup) survive the pointer
                    // leaving the bar surface.
                    onOpened: tray.openMenuCount++
                    onClosed: tray.openMenuCount--
                }
            }
        }
    }
}
