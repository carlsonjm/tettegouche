/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.ki18n

pragma ComponentBehavior: Bound

// The web browser's shelves, in Recent files' room under their heading: two
// rows of cards the size of Recent files' cards, as many across, eight to a
// page, a next page slid to with dots in the heading for where it has come
// to. Each card holds two rows of its sites, up to eight, each opened by a
// tap, over its name and how many it holds. Tapping the name opens the shelf
// in the same room: its sites and folders as pills, six rows to a page, with
// a way back and a way to open them all together as one group in the browser.
Item {
    id: shelves
    objectName: "saved-shelves"
    required property Item launcher
    required property SearchColors tone
    required property KI18nContext words
    // The shelves, as the browser's saved sites give them.
    property var items: []
    // Recent files' cards, which these match.
    property int columns: 4
    property real cardGap: 12
    property real cardHeight: 150
    property real headHeight: 40
    // The shelf and the folders opened, outermost first.
    property var path: []
    readonly property bool opened: path.length > 0
    readonly property var openedNode: opened ? path[path.length - 1] : null
    // Floating, the shelves and an opened shelf's sites start and end where
    // Favorites' pills and the first and last Recent app's icons do.
    property real inset: 0
    readonly property real cardWidth: (width - 2 * inset - cardGap * (columns - 1)) / columns
    readonly property int perPage: columns * 2
    readonly property int pages: Math.max(1, Math.ceil(items.length / perPage))
    // Floating, the room is only as tall as the cards need: one row where
    // one row holds every shelf, else two. In Spread it keeps two.
    property bool fitted: false
    readonly property int cardRows: !fitted || items.length > columns ? 2 : 1
    // Recent files' room, open or closed, so opening a shelf never moves
    // what is below.
    implicitHeight: headHeight + cardRows * cardHeight + (cardRows - 1) * cardGap

    function open(node) {
        path = path.concat([node])
        siteRow.restart()
    }
    function back() {
        path = path.slice(0, path.length - 1)
        siteRow.restart()
    }
    function reset() {
        path = []
        pageMotion.stop()
        cardRow.positionViewAtBeginning()
        cardRow.contentX = 0
        siteRow.restart()
    }
    onItemsChanged: reset()
    function choose(node) {
        if (node.folder) open(node)
        else launcher.runSaved(node.url)
    }
    // Every site in a shelf, its folders' too, in its order.
    function sitesIn(node) {
        let found = []
        for (const item of (node.items || [])) {
            if (item.folder) found = found.concat(sitesIn(item))
            else found.push(item.url)
        }
        return found
    }

    // A small button laid on the sheet: the way back, or opening them all.
    component Door: Item {
        id: door
        property string text
        property string glyph
        signal chosen()
        height: 32
        width: doorRow.implicitWidth + 24
        activeFocusOnTab: visible
        Accessible.role: Accessible.Button
        Accessible.name: door.text
        Accessible.onPressAction: door.chosen()
        Keys.onReturnPressed: door.chosen()
        Keys.onEnterPressed: door.chosen()
        Keys.onSpacePressed: door.chosen()
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: doorTap.pressed ? shelves.tone.doorPressed : doorHover.hovered ? shelves.tone.doorHover : "transparent"
            border.width: door.activeFocus ? 1.5 : 0
            border.color: shelves.tone.focusRing
            Behavior on color { ColorAnimation { duration: shelves.launcher.ms(120) } }
        }
        Row {
            id: doorRow
            anchors.centerIn: parent
            spacing: 4
            SuiteIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: door.glyph.length > 0
                glyph: door.glyph.length > 0 ? door.glyph : "chevron-left"
                width: 16
                height: 16
                opacity: 0.8
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: door.text.length > 0 && door.glyph.length === 0
                text: door.text
                color: shelves.launcher.secondaryText
                font.pixelSize: 13
            }
        }
        HoverHandler {
            id: doorHover
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: doorTap
            enabled: !shelves.launcher.guestDragged
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: door.chosen()
        }
    }

    // A site on a card: its mark straight on the shelf, opened by a tap.
    component CardSite: Item {
        id: site
        property var node
        Accessible.role: Accessible.Button
        Accessible.name: site.node ? site.node.title : ""
        Rectangle {
            anchors.fill: parent
            radius: 10
            // Straight on the shelf: no square of its own until pointed at.
            color: siteTap.pressed ? shelves.tone.tilePressed : siteHover.hovered ? shelves.tone.tileHover : "transparent"
            Behavior on color { ColorAnimation { duration: shelves.launcher.ms(120) } }
        }
        SavedSiteFace {
            anchors.centerIn: parent
            node: site.node
            // Every site's mark at 18, as in the pills.
            width: Math.round(Math.min(18, site.width * 0.7))
            height: width
        }
        HoverHandler {
            id: siteHover
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: siteTap
            enabled: !shelves.launcher.guestDragged && !shelves.launcher.applicationLaunchPending
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: shelves.choose(site.node)
            // Held, by a finger that has no hover, it names the site rather
            // than opening it.
            onLongPressed: {
                site.held = true
                letGo.stop()
            }
            onPressedChanged: if (!pressed && site.held) letGo.restart()
        }
        // A mark says little alone: its site's name shows on hover, or while
        // held and a moment after.
        property bool held: false
        Timer {
            id: letGo
            interval: 1500
            onTriggered: site.held = false
        }
        QQC2.ToolTip.visible: !!site.node && (site.held || siteHover.hovered)
        QQC2.ToolTip.text: site.node ? site.node.title : ""
        QQC2.ToolTip.delay: site.held ? 0 : 600
    }

    // The heading: "Shelves", or an opened shelf's way back, name and how
    // many it holds, with Open all as a group at its end.
    Text {
        objectName: "saved-shelves-title"
        x: 12
        height: shelves.headHeight
        visible: !shelves.opened
        verticalAlignment: Text.AlignVCenter
        text: shelves.words.i18n("Shelves")
        color: shelves.launcher.secondaryText
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }
    Row {
        x: 0
        height: shelves.headHeight
        spacing: 2
        visible: shelves.opened
        Door {
            objectName: "saved-shelf-back"
            anchors.verticalCenter: parent.verticalCenter
            glyph: "chevron-left"
            text: shelves.words.i18nc("leaves an opened shelf of saved sites", "Back")
            onChosen: shelves.back()
        }
        Text {
            objectName: "saved-shelf-title"
            anchors.verticalCenter: parent.verticalCenter
            text: shelves.openedNode ? shelves.openedNode.title : ""
            color: shelves.launcher.primaryText
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 6
            text: shelves.openedNode ? (shelves.openedNode.items || []).length : ""
            color: shelves.launcher.secondaryText
            font.pixelSize: 13
        }
    }
    Door {
        id: groupDoor
        objectName: "saved-shelf-group"
        anchors.right: parent.right
        y: (shelves.headHeight - height) / 2
        visible: shelves.opened && shelves.sitesIn(shelves.openedNode).length > 1
        text: shelves.words.i18nc("opens every site of a shelf together in the browser", "Open all as a group")
        onChosen: launcher.runSavedGroup(shelves.openedNode.title, shelves.sitesIn(shelves.openedNode))
    }

    // Where the cards, or an opened shelf's pills, have come to: a dot for
    // each page at the heading's end, before Open all as a group.
    PageDots {
        id: dots
        objectName: "saved-shelf-dots"
        launcher: shelves.launcher
        anchors.right: groupDoor.visible ? groupDoor.left : parent.right
        anchors.rightMargin: 8
        height: shelves.headHeight
        count: shelves.opened ? siteRow.pages.length : shelves.pages
        current: shelves.opened ? siteRow.page : cardRow.page
        onChosen: at => shelves.opened ? siteRow.toPage(at) : cardRow.toPage(at)
    }

    // The shelves, as cards, eight to a page.
    ListView {
        id: cardRow
        objectName: "saved-shelf-cards"
        x: shelves.inset
        y: shelves.headHeight
        width: parent.width - 2 * shelves.inset
        height: shelves.cardRows * shelves.cardHeight + (shelves.cardRows - 1) * shelves.cardGap
        visible: !shelves.opened
        orientation: ListView.Horizontal
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: count > 1
        model: shelves.pages
        // A drag a little way along turns one page, as a quick flick does; a
        // short or slow one, as a mouse makes, no longer slides back.
        property real dragFrom: 0
        onDraggingChanged: {
            if (dragging) {
                pageMotion.stop()
                dragFrom = contentX
                return
            }
            const room = Math.max(1, width)
            const from = Math.round(dragFrom / room)
            const moved = contentX - dragFrom
            let to = from
            if (moved > room * 0.12 || horizontalVelocity > 400) to = from + 1
            else if (moved < -room * 0.12 || horizontalVelocity < -400) to = from - 1
            to = Math.max(0, Math.min(count - 1, to))
            cancelFlick()
            pageMotion.to = to * room
            pageMotion.restart()
        }
        NumberAnimation {
            id: pageMotion
            target: cardRow
            property: "contentX"
            duration: shelves.launcher.ms(220)
            easing.type: Easing.OutCubic
        }

        readonly property int page: Math.round(contentX / Math.max(1, width))
        function toPage(at) {
            pageMotion.to = Math.max(0, Math.min(count - 1, at)) * width
            pageMotion.restart()
        }
        delegate: Item {
            id: cardPage
            required property int index
            width: cardRow.width
            height: cardRow.height
            Repeater {
                model: shelves.items.slice(cardPage.index * shelves.perPage, (cardPage.index + 1) * shelves.perPage)
                delegate: Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property int shelf: cardPage.index * shelves.perPage + index
                    objectName: "saved-shelf-" + shelf
                    x: (index % shelves.columns) * (shelves.cardWidth + shelves.cardGap)
                    y: Math.floor(index / shelves.columns) * (shelves.cardHeight + shelves.cardGap)
                    width: shelves.cardWidth
                    height: shelves.cardHeight
                    readonly property var sites: (modelData.items || []).slice(0, 8)
                    // One surface holds the sites; the name sits beneath it, on the
                    // sheet, so the shelf is a single box (Itasca: one box, one thing).
                    Rectangle {
                        width: card.width
                        height: card.height - 40
                        radius: shelves.launcher.paperRadius
                        color: shelves.tone.subtle
                    }
                    Grid {
                        id: siteGrid
                        x: 12
                        y: 12
                        columns: 4
                        spacing: 6
                        readonly property real tile: Math.min((card.width - 24 - 3 * spacing) / 4,
                                                              (card.height - 12 - 6 - 40 - spacing) / 2)
                        Repeater {
                            model: card.sites
                            delegate: CardSite {
                                required property var modelData
                                required property int index
                                objectName: "saved-shelf-" + card.shelf + "-site-" + index
                                node: modelData
                                width: siteGrid.tile
                                height: siteGrid.tile
                            }
                        }
                    }
                    // The name and how many it holds, which open the shelf.
                    Item {
                        id: nameRow
                        objectName: "saved-shelf-" + card.shelf + "-name"
                        x: 0
                        y: card.height - 40
                        width: card.width
                        height: 40
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Button
                        Accessible.name: card.modelData.title
                        Accessible.onPressAction: shelves.open(card.modelData)
                        Keys.onReturnPressed: shelves.open(card.modelData)
                        Keys.onEnterPressed: shelves.open(card.modelData)
                        Keys.onSpacePressed: shelves.open(card.modelData)
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: shelves.launcher.paperRadius - 2
                            color: nameTap.pressed ? shelves.tone.tilePressed : nameHover.hovered ? shelves.tone.tileHover : "transparent"
                            border.width: nameRow.activeFocus ? 1.5 : 0
                            border.color: shelves.tone.focusRing
                        }
                        Row {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: card.modelData.title
                                color: shelves.launcher.primaryText
                                font.pixelSize: 15
                                elide: Text.ElideRight
                                width: Math.min(implicitWidth, card.width - 24 - 60)
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: (card.modelData.items || []).length
                                color: shelves.launcher.secondaryText
                                font.pixelSize: 13
                            }
                            SuiteIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                glyph: "chevron-right"
                                width: 14
                                height: 14
                                opacity: 0.66
                            }
                        }
                        HoverHandler {
                            id: nameHover
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
                            cursorShape: Qt.PointingHandCursor
                        }
                        TapHandler {
                            id: nameTap
                            enabled: !shelves.launcher.guestDragged
                            gesturePolicy: TapHandler.ReleaseWithinBounds
                            onTapped: shelves.open(card.modelData)
                        }
                    }
                }
            }
        }
    }

    // An opened shelf: its sites and folders as pills, six rows to a page.
    SavedPills {
        id: siteRow
        objectName: "saved-shelf-sites"
        x: shelves.inset
        y: shelves.headHeight
        width: parent.width - 2 * shelves.inset
        height: shelves.cardRows * shelves.cardHeight + (shelves.cardRows - 1) * shelves.cardGap
        visible: shelves.opened
        launcher: shelves.launcher
        tone: shelves.tone
        // As many rows as the room holds: six in two rows of cards' room,
        // two in one.
        rows: shelves.cardRows === 2 ? 6 : 2
        items: shelves.openedNode ? (shelves.openedNode.items || []) : []
        namePrefix: "saved-shelf-site-"
        onChosen: node => shelves.choose(node)
    }
}
