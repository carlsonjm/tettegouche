/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

pragma ComponentBehavior: Bound

// Where a row slid by pages has come to: a dot for each page, the current one
// brighter, shown only where there is more than one. A dot takes the row to
// its page.
// Each dot is placed by its own number rather than by a Row, which does not
// lay out again children made while it was hidden; each takes a press over
// a comfortable square around it, for a mouse or a finger.
Item {
    id: dots
    required property Item launcher
    property int count: 0
    property int current: 0
    readonly property real slot: 24
    signal chosen(int page)
    implicitWidth: count * slot
    implicitHeight: 40
    width: implicitWidth
    visible: count > 1
    Repeater {
        model: dots.count
        delegate: Item {
            id: dot
            required property int index
            x: dot.index * dots.slot
            width: dots.slot
            height: dots.height
            Rectangle {
                anchors.centerIn: parent
                width: 6
                height: 6
                radius: 3
                color: dots.launcher.primaryText
                opacity: dots.current === dot.index ? 0.9 : 0.3
                Behavior on opacity { NumberAnimation { duration: dots.launcher.ms(120) } }
            }
            HoverHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad | PointerDevice.Stylus
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: dots.chosen(dot.index)
            }
        }
    }
}
