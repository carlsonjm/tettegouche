/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.ki18n
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

pragma ComponentBehavior: Bound

// Before anything is typed, under the field: the applications and
// the files used lately, each in a labelled section of its own,
// eight of each, and none pinned, open or hidden; and where Output
// Browser is installed, its favorites and its shelves. Each section has
// its setting, and what is on sets how tall Search rests: the
// field alone, or Medium with either section on. Taller than Medium, they
// scroll inside it, fading at its foot.
Flickable {
    id: firstRow
    objectName: "first-row"
    // The launcher whose state this draws, and the parts of its sheet it
    // lines up with.
    required property Item launcher
    required property SearchColors tone
    required property KI18nContext words
    required property Item modeRow
    required property Item searchField
    required property Item sheet

    // Under the finger a piece lifts, as an object would: a little larger, a
    // step lighter, with a soft shadow beneath it.
    component LiftShadow: Item {
        id: shadow
        property bool lifted: false
        property real cornerRadius: launcher.paperRadius
        anchors.fill: parent
        z: -1
        opacity: lifted ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: launcher.ms(120); easing.type: Easing.OutCubic } }
        Repeater {
            model: [{ grow: 6, drop: 7, alpha: 0.10 }, { grow: 3, drop: 4, alpha: 0.16 }, { grow: 1, drop: 2, alpha: 0.22 }]
            Rectangle {
                required property var modelData
                x: -modelData.grow
                y: -modelData.grow + modelData.drop
                width: shadow.width + 2 * modelData.grow
                height: shadow.height + 2 * modelData.grow
                radius: shadow.cornerRadius + modelData.grow
                // A shadow is dark on any ground.
                color: Qt.rgba(0, 0, 0, modelData.alpha)
            }
        }
    }

    // An application used lately: its icon, large, and its whole name on up
    // to two lines.
    component RecentApp: Item {
        id: tile
        required property int index
        required property var model
        readonly property bool mine: tile.model.kind === "application"
        objectName: mine ? "recent-" + index : ""
        activeFocusOnTab: visible
        Accessible.role: Accessible.Button
        Accessible.name: tile.model.name
        Keys.onReturnPressed: launcher.runRecent(tile.index, tile.model.name)
        Keys.onEnterPressed: launcher.runRecent(tile.index, tile.model.name)
        Keys.onSpacePressed: launcher.runRecent(tile.index, tile.model.name)
        Rectangle {
            id: tileFace
            anchors.fill: parent
            anchors.leftMargin: 2
            anchors.rightMargin: 2
            radius: launcher.paperRadius
            color: tileTap.pressed ? tone.tilePressed : tileHover.hovered ? tone.tileHover : "transparent"
            scale: tileTap.pressed ? 1.04 : 1
            Behavior on scale { NumberAnimation { duration: launcher.ms(120); easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: launcher.ms(120) } }
            LiftShadow { lifted: tileTap.pressed }
            Kirigami.Icon {
                x: (parent.width - 56) / 2
                y: 12
                width: 56
                height: 56
                source: tile.model.icon
            }
            AppName {
                x: 6
                y: 12 + 56 + 8
                width: parent.width - 12
                text: tile.model.name
                color: launcher.primaryText
                naturalSize: 13
            }
        }
        Rectangle {
            anchors.fill: tileFace
            anchors.margins: -2
            radius: launcher.paperRadius + 2
            color: "transparent"
            border.width: 1.5
            border.color: tone.focusRing
            visible: tile.activeFocus
        }
        HoverHandler {
            id: tileHover
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: tileTap
            enabled: !launcher.guestDragged && !launcher.applicationLaunchPending
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: launcher.runRecent(tile.index, tile.model.name)
        }
    }

    // A file used lately, as a card of paper: its picture, or its kind's icon
    // where it has none, its name, and the folder it is in with when.
    component RecentFile: Item {
        id: card
        required property int index
        required property var model
        readonly property bool mine: card.model.kind === "file"
        readonly property bool pictured: (card.model.thumbnail || "").length > 0
        objectName: mine ? "recent-" + index : ""
        activeFocusOnTab: visible
        Accessible.role: Accessible.Button
        Accessible.name: card.model.name
        Keys.onReturnPressed: launcher.runRecent(card.index, card.model.name)
        Keys.onEnterPressed: launcher.runRecent(card.index, card.model.name)
        Keys.onSpacePressed: launcher.runRecent(card.index, card.model.name)
        Rectangle {
            id: cardFace
            anchors.fill: parent
            radius: launcher.paperRadius
            color: cardTap.pressed ? tone.tilePressed : cardHover.hovered ? tone.tileHover : tone.subtle
            scale: cardTap.pressed ? 1.03 : 1
            Behavior on scale { NumberAnimation { duration: launcher.ms(120); easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: launcher.ms(120) } }
            LiftShadow { lifted: cardTap.pressed }
            Rectangle {
                id: preview
                x: 8
                y: 8
                width: parent.width - 16
                height: Math.max(24, parent.height - 8 - 50)
                radius: 6
                color: tone.subtle
                clip: true
                Image {
                    anchors.fill: parent
                    visible: card.pictured
                    source: card.pictured ? card.model.thumbnail : ""
                    sourceSize: Qt.size(Math.ceil(preview.width * 2), Math.ceil(preview.height * 2))
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                Kirigami.Icon {
                    anchors.centerIn: parent
                    visible: !card.pictured
                    width: Math.min(48, preview.height - 16)
                    height: width
                    source: card.model.icon
                }
            }
            Text {
                id: cardName
                x: 12
                y: preview.y + preview.height + 8
                width: parent.width - 24
                elide: Text.ElideMiddle
                text: card.model.name
                color: launcher.primaryText
                font.pixelSize: 15
            }
            Text {
                x: 12
                y: cardName.y + cardName.height + 2
                width: parent.width - 24
                elide: Text.ElideRight
                text: launcher.usedWhere(card.model.where || "", card.model.when)
                color: launcher.secondaryText
                font.pixelSize: 12
            }
        }
        Rectangle {
            anchors.fill: cardFace
            anchors.margins: -2
            radius: launcher.paperRadius + 2
            color: "transparent"
            border.width: 1.5
            border.color: tone.focusRing
            visible: card.activeFocus
        }
        HoverHandler {
            id: cardHover
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: cardTap
            enabled: !launcher.guestDragged && !launcher.applicationLaunchPending
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: launcher.runRecent(card.index, card.model.name)
        }
    }

    // A section's heading on the first screen, and See all at its end, which
    // opens the mode that holds everything of its kind.
    component SectionHead: Item {
        id: head
        property string title
        property string prefix
        property bool seeAllShown: true
        property string seeAllText: words.i18n("See all")
        // Where the row under it is slid by pages, a dot for each before See all.
        property int pageCount: 0
        property int page: 0
        signal seeAll()
        signal pageChosen(int at)
        // Floating, the title and See all's words sit on the field's own
        // edges, as every row under them does; in Spread, set in from them.
        readonly property real inset: firstRow.edgeInset
        height: 40
        PageDots {
            objectName: head.prefix + "-dots"
            launcher: firstRow.launcher
            anchors.right: seeAllPlace.visible ? seeAllPlace.left : parent.right
            anchors.rightMargin: seeAllPlace.visible ? 0 : 8
            height: 40
            count: head.pageCount
            current: head.page
            onChosen: at => head.pageChosen(at)
        }
        Text {
            x: head.inset
            anchors.verticalCenter: parent.verticalCenter
            text: head.title
            color: launcher.secondaryText
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Item {
            id: seeAllPlace
            objectName: head.prefix + "-see-all"
            anchors.right: parent.right
            // Its pill pads its words by 12; floating, it reaches past the edge
            // by that much so the chevron ends on it.
            anchors.rightMargin: head.inset - 12
            width: seeAllRow.implicitWidth + 24
            height: 40
            visible: head.seeAllShown
            activeFocusOnTab: visible
            Accessible.role: Accessible.Button
            Accessible.name: words.i18nc("opens everything of a recent section's kind", "See all %1", head.title)
            Accessible.onPressAction: head.seeAll()
            Keys.onReturnPressed: head.seeAll()
            Keys.onEnterPressed: head.seeAll()
            Keys.onSpacePressed: head.seeAll()
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 32
                radius: height / 2
                color: seeAllTap.pressed ? tone.doorPressed : seeAllHover.hovered ? tone.doorHover : "transparent"
                border.width: parent.activeFocus ? 1.5 : 0
                border.color: tone.focusRing
                Behavior on color { ColorAnimation { duration: launcher.ms(120) } }
            }
            Row {
                id: seeAllRow
                anchors.centerIn: parent
                spacing: 4
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: head.seeAllText
                    color: launcher.secondaryText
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
                id: seeAllHover
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                id: seeAllTap
                enabled: !launcher.guestDragged
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: head.seeAll()
            }
        }
    }

    readonly property bool appsShown: launcher.recentApps && !!launcher.recentUse
    readonly property bool filesShown: launcher.recentFiles && !!launcher.recentUse
    // The web browser's favorites and shelves, where it has saved any.
    readonly property var savedSites: launcher.savedSites
    readonly property bool favoritesShown: launcher.savedFavorites && !!savedSites && savedSites.available
        && (savedSites.favorites || []).length > 0
    readonly property bool shelvesShown: launcher.savedShelves && !!savedSites && savedSites.available
        && (savedSites.shelves || []).length > 0
    readonly property int sections: (appsShown ? 1 : 0) + (filesShown ? 1 : 0)
        + (favoritesShown ? 1 : 0) + (shelvesShown ? 1 : 0)
    // The Visual sheet's steps: a section apart by the surface's
    // 24, cards by the standard 12.
    readonly property real gap: 24
    readonly property real headHeight: 40
    readonly property real appHeight: 116
    readonly property real cardGap: 12
    // The files' cards, two rows of them, when the files rest
    // alone; with the applications above, they share what is left.
    readonly property real cardHeight: 150
    readonly property int offered: launcher.recentUse ? launcher.recentUse.count : 0
    readonly property int appsOffered: launcher.recentUse
        ? Math.max(0, Math.min(offered, launcher.recentUse.applicationCount || 0)) : 0
    readonly property int filesOffered: offered - appsOffered
    // Eight applications where they fit at 72 each, fewer on a
    // narrow sheet; four columns of files, at least two.
    readonly property int appColumns: Math.max(1, Math.min(8, Math.floor(width / 72)))
    readonly property real appWidth: width / appColumns
    // Where text and icons start in from the field's edges: on them when
    // floating, so field, headings, favorites and apps share one left and one
    // right edge; 12 in Spread, whose geometry is its own.
    readonly property real edgeInset: fitted ? 0 : 12
    // An app's tile. In Spread each has an even share of the width, its icon
    // centred. Floating, the icons are spread so the first starts on the left
    // edge and the last ends on the right one; each tile stays centred on its
    // icon, so its name and lit face may reach a little past the edge.
    function appX(index) {
        if (!fitted || appColumns < 2) return index * appWidth
        const icon = 56
        return index * (width - icon) / (appColumns - 1) - (appWidth - icon) / 2
    }
    readonly property int fileColumns: Math.max(2, Math.min(4, Math.floor((width + cardGap) / (136 + cardGap))))
    readonly property real fileWidth: (width - cardGap * (fileColumns - 1)) / fileColumns
    readonly property real appsReach: appsShown ? headHeight + appHeight : 0
    // Floating, each section takes only the rows it fills, within its
    // limits: Favorites one or two rows of pills, Shelves and Recent files
    // one or two rows of cards, and Search ends under the last. In Spread,
    // where Search takes the place beside the middle card, each keeps its
    // full room.
    readonly property bool fitted: !launcher.launcherController || !launcher.launcherController.guestMode
    // Favorites take Recent apps' room and Shelves Recent files', so any
    // two of them fill Search's largest size as the first two do.
    // Floating, one row of favorites takes just its pills and the gap above
    // them, so the next heading follows as closely as any section does.
    readonly property real favoritesHeight: fitted && savedFavorites.rowsUsed === 1 ? 52 : appHeight
    readonly property real favoritesReach: headHeight + favoritesHeight
    readonly property real shelvesReach: shelvesShown ? savedShelves.implicitHeight : 0
    readonly property int filesWanted: fitted && filesOffered <= fileColumns ? 1 : 2
    readonly property real filesReach: headHeight + filesWanted * cardHeight + (filesWanted - 1) * cardGap
    // The sections in the order Settings gives them; one it does not name
    // takes its first place: Recent apps, Favorites, Shelves, Recent files.
    readonly property var order: {
        const first = ["apps", "favorites", "shelves", "files"]
        const given = (launcher.sectionOrder || []).filter((id, at, all) => first.indexOf(id) >= 0 && all.indexOf(id) === at)
        for (let at = 0; at < first.length; ++at) {
            const id = first[at]
            if (given.indexOf(id) >= 0) continue
            // After every one that comes before it in the first order,
            // wherever Settings has put them.
            let before = -1
            for (const earlier of first.slice(0, at)) before = Math.max(before, given.indexOf(earlier))
            given.splice(before + 1, 0, id)
        }
        return given
    }
    function shown(id) {
        return id === "apps" ? appsShown : id === "favorites" ? favoritesShown
            : id === "shelves" ? shelvesShown : id === "files" ? filesShown : false
    }
    function reachOf(id, filesHeight) {
        return id === "apps" ? appsReach : id === "favorites" ? favoritesReach
            : id === "shelves" ? shelvesReach : filesHeight
    }
    // How tall its sections are at rest, which sizes the sheet.
    readonly property real naturalHeight: {
        let total = 0, count = 0
        for (const id of order) {
            if (!shown(id)) continue
            total += reachOf(id, filesReach) + (count > 0 ? gap : 0)
            ++count
        }
        return total
    }
    // Where each section starts, the files as they are laid out.
    readonly property var places: {
        const found = {}
        const filesHeight = headHeight + fileRows * fileHeight + Math.max(0, fileRows - 1) * cardGap
        let y = 0, count = 0
        for (const id of order) {
            if (!shown(id)) continue
            if (count > 0) y += gap
            found[id] = y
            y += reachOf(id, filesHeight)
            ++count
        }
        return found
    }
    // Recent files above Recent apps where Settings puts them first.
    readonly property bool filesFirst: order.indexOf("files") < order.indexOf("apps")
    readonly property real filesY: places.files || 0
    readonly property real appsY: places.apps || 0
    readonly property real favoritesY: places.favorites || 0
    readonly property real shelvesY: places.shelves || 0
    // More than Search's Medium holds scrolls, the files keeping their two
    // full rows. Only an older Kadunce's fixed guest place still fits them
    // in, a row of files at the least; where even that is too little for
    // everything else, it scrolls too, so no section is lost.
    readonly property bool fixedPlace: !!launcher.launcherController
        && launcher.launcherController.guestMode && !launcher.launcherController.guestSizesItself
    readonly property bool fitsFixed: filesShown
        ? height - (naturalHeight - filesReach) - headHeight >= 96
        : naturalHeight <= height + 0.5
    readonly property bool scrolls: !!launcher.launcherController
        && (!fixedPlace || !fitsFixed)
        && naturalHeight > height + 0.5
    contentWidth: width
    contentHeight: scrolls ? naturalHeight : height
    flickableDirection: Flickable.VerticalFlick
    boundsBehavior: Flickable.StopAtBounds
    interactive: scrolls
    clip: scrolls
    // What the files have once every other section has its room.
    readonly property real filesRoom: Math.max(0, contentHeight - (naturalHeight - (filesShown ? filesReach : 0)) - headHeight)
    readonly property int fileRows: filesRoom >= 2 * 96 + cardGap ? 2 : filesRoom >= 96 ? 1 : 0
    readonly property real fileHeight: fileRows > 0
        ? Math.min(176, (filesRoom - cardGap * (fileRows - 1)) / fileRows) : 0
    readonly property real reach: gap + height
    readonly property bool fits: sections > 0
    // The row arrives as one group. Typing sends it away, sinking
    // a little, and clearing the field brings it back the same way
    // it first came.
    readonly property int doors: 0
    readonly property int step: 260
    readonly property int stagger: 45
    readonly property int span: step + doors * stagger
    // 1 while the first screen rests under the field.
    property real rest: 1
    // How far the arrival has come, across every piece.
    property real arrival: 1
    function reveal(order) {
        if (launcher.reducedMotion) return arrival
        const t = Math.max(0, Math.min(1, (arrival * span - order * stagger) / step))
        return 1 - Math.pow(1 - t, 3)
    }
    function arrive(delay, again) {
        contentY = 0
        leaving.stop()
        // Caught on its way out, it comes straight back.
        if (!again && rest > 0 && arrival >= 1) {
            returning.restart()
            return
        }
        arriving.stop()
        returning.stop()
        arrival = 0
        rest = 1
        arriving.delay = Math.max(1, delay)
        arriving.start()
    }
    // Where Search opens, the row is there from the first frame.
    function settle() {
        contentY = 0
        // Opened shelves and folders close again each time Search opens.
        savedFavorites.reset()
        savedShelves.reset()
        leaving.stop()
        arriving.stop()
        returning.stop()
        arrival = 1
        rest = resting ? 1 : 0
    }
    function leave() {
        arriving.stop()
        returning.stop()
        leaving.restart()
    }
    SequentialAnimation {
        id: arriving
        property int delay: 1
        PauseAnimation { duration: arriving.delay }
        NumberAnimation {
            target: firstRow
            property: "arrival"
            to: 1
            duration: launcher.reducedMotion ? 120 : firstRow.span
        }
    }
    NumberAnimation {
        id: returning
        target: firstRow
        property: "rest"
        to: 1
        duration: launcher.own(140)
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: leaving
        target: firstRow
        property: "rest"
        to: 0
        duration: launcher.reducedMotion ? 90 : 150
        easing.type: Easing.InCubic
    }
    readonly property bool resting: searchField.idle
    onRestingChanged: resting ? arrive(1) : leave()
    x: 0
    y: searchField.y + searchField.height + gap
    width: parent.width
    height: Math.max(0, parent.height - y)
    opacity: fits && !launcher.helpersShown && !launcher.peopleShown && !launcher.applicationLaunchPending
        ? rest * Math.max(0, 1 - launcher.drawerProgress * 3)
            * Math.max(0, 1 - launcher.modeProgress * 3) : 0
    visible: opacity > 0
    enabled: resting && opacity > 0.5 && !launcher.drawerOpen && !launcher.modeOpen
    transform: Translate { y: launcher.reducedMotion ? 0 : (1 - firstRow.rest) * 6 }

    SectionHead {
        id: appsHead
        objectName: "recent-apps"
        visible: firstRow.appsShown
        y: firstRow.appsY
        width: parent.width
        title: words.i18n("Recent apps")
        prefix: "recent-apps"
        opacity: firstRow.reveal(firstRow.doors)
        onSeeAll: modeRow.show("apps")
    }
    Text {
        objectName: "recent-apps-empty"
        x: firstRow.edgeInset
        y: firstRow.appsY + firstRow.headHeight + (firstRow.appHeight - height) / 2
        visible: firstRow.appsShown && firstRow.appsOffered === 0
        text: words.i18n("Apps you used lately show up here when they aren't open or in the dock.")
        color: launcher.secondaryText
        font.pixelSize: 13
    }
    Repeater {
        model: firstRow.appsShown ? launcher.recentUse : null
        delegate: RecentApp {
            id: recentApp
            readonly property real reveal: firstRow.reveal(firstRow.doors)
            x: firstRow.appX(index)
            y: firstRow.appsY + firstRow.headHeight
            width: firstRow.appWidth
            height: firstRow.appHeight
            visible: mine && index < Math.min(firstRow.appColumns, firstRow.appsOffered)
            opacity: reveal
            transform: Translate { y: launcher.reducedMotion ? 0 : (1 - recentApp.reveal) * 10 }
        }
    }
    SectionHead {
        id: filesHead
        objectName: "recent-files"
        visible: firstRow.filesShown && firstRow.fileRows > 0
        y: firstRow.filesY
        width: parent.width
        title: words.i18n("Recent files")
        prefix: "recent-files"
        seeAllShown: launcher.fileBrowser !== null
        opacity: firstRow.reveal(firstRow.doors)
        onSeeAll: modeRow.show("files")
    }
    Text {
        objectName: "recent-files-empty"
        x: firstRow.edgeInset
        y: firstRow.filesY + firstRow.headHeight + 12
        visible: filesHead.visible && firstRow.filesOffered === 0
        text: words.i18n("The files you open show up here.")
        color: launcher.secondaryText
        font.pixelSize: 13
    }
    Repeater {
        model: firstRow.filesShown ? launcher.recentUse : null
        delegate: RecentFile {
            id: recentFile
            readonly property int place: index - firstRow.appsOffered
            readonly property real reveal: firstRow.reveal(firstRow.doors)
            x: (place % firstRow.fileColumns) * (firstRow.fileWidth + firstRow.cardGap)
            y: firstRow.filesY + firstRow.headHeight
                + Math.floor(place / firstRow.fileColumns) * (firstRow.fileHeight + firstRow.cardGap)
            width: firstRow.fileWidth
            height: firstRow.fileHeight
            visible: mine && place >= 0 && place < firstRow.fileColumns * firstRow.fileRows
            opacity: reveal
            transform: Translate { y: launcher.reducedMotion ? 0 : (1 - recentFile.reveal) * 10 }
        }
    }
    SectionHead {
        id: favoritesHead
        objectName: "saved-favorites-head"
        visible: firstRow.favoritesShown
        y: firstRow.favoritesY
        width: parent.width
        title: words.i18nc("the web browser's favorite sites", "Favorites")
        prefix: "saved-favorites"
        seeAllShown: !!firstRow.savedSites && firstRow.savedSites.allSitesOffered
        seeAllText: words.i18nc("opens the web browser's page of every saved site", "All saved sites")
        pageCount: savedFavorites.pages
        page: savedFavorites.page
        onPageChosen: at => savedFavorites.toPage(at)
        opacity: firstRow.reveal(firstRow.doors)
        onSeeAll: launcher.runAllSaved()
    }
    SavedFavorites {
        id: savedFavorites
        launcher: firstRow.launcher
        tone: firstRow.tone
        words: firstRow.words
        visible: firstRow.favoritesShown
        x: 0
        y: firstRow.favoritesY + firstRow.headHeight
        width: parent.width
        height: firstRow.favoritesHeight
        items: firstRow.savedSites ? (firstRow.savedSites.favorites || []) : []
        opacity: firstRow.reveal(firstRow.doors)
    }
    SavedShelves {
        id: savedShelves
        launcher: firstRow.launcher
        tone: firstRow.tone
        words: firstRow.words
        visible: firstRow.shelvesShown
        x: 0
        y: firstRow.shelvesY
        width: parent.width
        height: implicitHeight
        items: firstRow.savedSites ? (firstRow.savedSites.shelves || []) : []
        columns: firstRow.fileColumns
        fitted: firstRow.fitted
        cardGap: firstRow.cardGap
        cardHeight: firstRow.cardHeight
        headHeight: firstRow.headHeight
        opacity: firstRow.reveal(firstRow.doors)
    }
    // What goes on below fades at the sheet's foot.
    Rectangle {
        objectName: "first-row-fade"
        parent: firstRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 32
        visible: firstRow.scrolls && firstRow.contentY < firstRow.contentHeight - firstRow.height - 1
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(launcher.surfaceColor.r, launcher.surfaceColor.g, launcher.surfaceColor.b, 0) }
            GradientStop { position: 1; color: launcher.surfaceColor }
        }
    }
}
