/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.ki18n

pragma ComponentBehavior: Bound

// The web browser's favorites, as one row of chips under their heading:
// each a site's mark and its name, opened in the browser by a tap. A
// folder's chip opens the folder in the row, with a chip back out first.
// More than the row holds slides along under the finger.
Flickable {
    id: favorites
    objectName: "saved-favorites"
    required property Item launcher
    required property SearchColors tone
    required property KI18nContext words
    // The favorites, as the browser's saved sites give them.
    property var items: []
    // The folders opened, outermost first.
    property var path: []
    readonly property var shown: path.length > 0 ? (path[path.length - 1].items || []) : items
    readonly property real chipHeight: 40
    function back() {
        path = path.slice(0, path.length - 1)
        contentX = 0
    }
    function choose(node) {
        if (node.folder) {
            path = path.concat([node])
            contentX = 0
            return
        }
        launcher.runSaved(node.url)
    }
    // Every time Search opens, the row starts from the favorites themselves.
    function reset() {
        path = []
        contentX = 0
    }
    onItemsChanged: reset()

    height: chipHeight
    contentWidth: chips.width
    contentHeight: height
    flickableDirection: Flickable.HorizontalFlick
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentWidth > width
    clip: true

    component Chip: Item {
        id: chip
        property string title
        property var node: null
        property bool backward: false
        signal chosen()
        height: favorites.chipHeight
        width: chipRow.implicitWidth + 32
        activeFocusOnTab: visible
        Accessible.role: Accessible.Button
        Accessible.name: chip.title
        Accessible.onPressAction: chip.chosen()
        Keys.onReturnPressed: chip.chosen()
        Keys.onEnterPressed: chip.chosen()
        Keys.onSpacePressed: chip.chosen()
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: chipTap.pressed ? favorites.tone.tilePressed
                : chipHover.hovered ? favorites.tone.tileHover : favorites.tone.subtle
            border.width: chip.activeFocus ? 1.5 : 0
            border.color: favorites.tone.focusRing
            Behavior on color { ColorAnimation { duration: favorites.launcher.ms(120) } }
        }
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 10
            SuiteIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.backward
                glyph: "chevron-left"
                width: 16
                height: 16
                opacity: 0.8
            }
            SavedSiteFace {
                anchors.verticalCenter: parent.verticalCenter
                visible: !chip.backward
                node: chip.node
                width: 18
                height: 18
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.title
                color: favorites.launcher.primaryText
                font.pixelSize: 15
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 200)
            }
        }
        HoverHandler {
            id: chipHover
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            id: chipTap
            enabled: !favorites.launcher.guestDragged && !favorites.launcher.applicationLaunchPending
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: chip.chosen()
        }
    }

    Row {
        id: chips
        spacing: 12
        Chip {
            objectName: "saved-favorites-back"
            visible: favorites.path.length > 0
            backward: true
            title: favorites.path.length > 0 ? favorites.path[favorites.path.length - 1].title : ""
            onChosen: favorites.back()
        }
        Repeater {
            model: favorites.shown
            delegate: Chip {
                required property var modelData
                required property int index
                objectName: "saved-favorite-" + index
                node: modelData
                title: modelData.title
                onChosen: favorites.choose(modelData)
            }
        }
    }
}
