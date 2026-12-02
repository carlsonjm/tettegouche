/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

pragma ComponentBehavior: Bound

// Where a row slid by pages has come to: a dot for each page, the current one
// brighter, shown only where there is more than one. A dot takes the row to
// its page.
Row {
    id: dots
    required property Item launcher
    property int count: 0
    property int current: 0
    signal chosen(int page)
    spacing: 2
    visible: count > 1
    Repeater {
        model: dots.count
        delegate: Item {
            id: dot
            required property int index
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 24
            Rectangle {
                anchors.centerIn: parent
                width: 6
                height: 6
                radius: 3
                color: dots.launcher.primaryText
                opacity: dots.current === dot.index ? 0.9 : 0.3
                Behavior on opacity { NumberAnimation { duration: dots.launcher.ms(120) } }
            }
            TapHandler {
                onTapped: dots.chosen(dot.index)
            }
        }
    }
}
