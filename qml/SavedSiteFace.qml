/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

// A saved site's mark: its own small picture where the browser kept one, a
// globe where it did not, and a folder for a folder of sites.
Item {
    id: face
    // The site or folder, as the browser's saved sites give it.
    property var node: ({})
    readonly property bool pictured: !!face.node && !face.node.folder && (face.node.icon || "").length > 0
    Image {
        anchors.fill: parent
        visible: face.pictured && status === Image.Ready
        source: face.pictured ? face.node.icon : ""
        sourceSize: Qt.size(Math.ceil(face.width * 2), Math.ceil(face.height * 2))
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
    }
    SuiteIcon {
        anchors.centerIn: parent
        width: face.width * 0.9
        height: face.height * 0.9
        visible: !face.pictured
        glyph: face.node && face.node.folder ? "folder" : "globe"
        opacity: 0.8
    }
}
