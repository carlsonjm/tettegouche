/*
    SPDX-FileCopyrightText: 2026 Jared Carlson
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

// A saved site's mark, every one the same size: its own picture where the
// browser kept one, drawn at the place's full size, and a round tile with the
// site's first letter where it kept none or the picture will not load. A
// tile's colour comes from the site's address, so a site keeps its colour.
// A folder of sites shows a folder.
Item {
    id: face
    // The site or folder, as the browser's saved sites give it.
    property var node: ({})
    readonly property bool folder: !!face.node && !!face.node.folder
    readonly property bool pictured: !!face.node && !face.folder && (face.node.icon || "").length > 0
    readonly property bool lettered: !face.folder && (!face.pictured || picture.status === Image.Error)
    // The site's address without its scheme or a leading www.
    readonly property string host: {
        const url = face.node && face.node.url ? String(face.node.url) : ""
        const found = /^[a-z][a-z0-9+.-]*:\/\/([^/?#:]+)/i.exec(url)
        return (found ? found[1] : url).toLowerCase().replace(/^www\./, "")
    }
    readonly property string letter: {
        const named = face.node && face.node.title ? String(face.node.title).trim() : ""
        const from = named.length > 0 ? named : face.host
        // The first letter or digit, past any mark or space.
        for (const char of from)
            if (char.toLowerCase() !== char.toUpperCase() || (char >= "0" && char <= "9")) return char.toLocaleUpperCase()
        return "?"
    }
    // Quiet colours that sit on Piano and on a light theme alike.
    readonly property var colours: ["#4F6FA8", "#3E8A78", "#9A6A36", "#8F5068", "#6A5AA0", "#567F38", "#A04E42", "#357D93"]
    readonly property color tileColour: {
        const key = face.host.length > 0 ? face.host : face.letter
        let hash = 0
        for (let at = 0; at < key.length; ++at) hash = (hash * 31 + key.charCodeAt(at)) >>> 0
        return face.colours[hash % face.colours.length]
    }
    Image {
        id: picture
        anchors.fill: parent
        visible: face.pictured && status === Image.Ready
        source: face.pictured ? face.node.icon : ""
        // Loaded at the screen's pixels for the place, so a large picture is
        // scaled down once, cleanly; read afresh, as the browser rewrites a
        // site's picture in place when it saves a larger one.
        sourceSize: Qt.size(Math.ceil(face.width * Screen.devicePixelRatio), Math.ceil(face.height * Screen.devicePixelRatio))
        fillMode: Image.PreserveAspectFit
        cache: false
        asynchronous: true
        smooth: true
        mipmap: true
    }
    Rectangle {
        id: tile
        objectName: "saved-site-letter"
        anchors.fill: parent
        radius: width / 2
        visible: face.lettered
        color: face.tileColour
        Text {
            anchors.centerIn: parent
            text: face.letter
            color: "#F8F8FF"
            font.pixelSize: Math.round(face.height * 0.56)
            font.weight: Font.DemiBold
        }
    }
    SuiteIcon {
        anchors.centerIn: parent
        width: face.width * 0.9
        height: face.height * 0.9
        visible: face.folder
        glyph: "folder"
        opacity: 0.8
    }
}
