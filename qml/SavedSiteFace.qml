/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

// A saved site's mark: its own small picture where the browser kept one, a
// globe where it did not, and a folder for a folder of sites. A picture is
// never drawn larger than its own pixels, so none is ever blurred: one with
// fewer than the place asks for shows at its own size, centred.
Item {
    id: face
    // The site or folder, as the browser's saved sites give it.
    property var node: ({})
    readonly property bool pictured: !!face.node && !face.node.folder && (face.node.icon || "").length > 0
    Image {
        id: picture
        // The picture's own size in the screen's points.
        readonly property real own: Math.max(sourceSize.width, sourceSize.height) / Math.max(1, Screen.devicePixelRatio)
        readonly property real side: own > 0 ? Math.min(face.width, own) : face.width
        anchors.centerIn: parent
        width: side
        height: side
        visible: face.pictured && status === Image.Ready
        source: face.pictured ? face.node.icon : ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
    }
    SuiteIcon {
        anchors.centerIn: parent
        width: face.width * 0.9
        height: face.height * 0.9
        visible: !face.pictured || picture.status === Image.Error
        glyph: face.node && face.node.folder ? "folder" : "globe"
        opacity: 0.8
    }
}
