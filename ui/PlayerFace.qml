// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

Item {
    id:face
    required property string player
    required property string skin
    readonly property bool ready:base.status===Image.Ready && base.sourceSize.width===64 &&
        (base.sourceSize.height===64 || base.sourceSize.height===32)
    Rectangle {
        anchors.fill:parent;radius:width*.25;color:"#292929";visible:!face.ready
        KumareText {anchors.centerIn:parent;text:face.player.slice(0,1).toUpperCase();font.pixelSize:parent.width*.55;font.weight:Font.Bold}
        Glyph {anchors.centerIn:parent;visible:!face.player;text:"person";font.pixelSize:parent.width*.65}
    }
    // Both modern and legacy atlases use (8,8) for the face and (40,8) for the hat.
    Item {
        anchors.fill:parent;clip:true;visible:face.ready
        Image {
            id:base;source:face.player?face.skin:"";asynchronous:true;smooth:false
            x:-face.width;y:-face.height;width:face.width*8;height:face.height*sourceSize.height/8
        }
        Image {
            source:base.source;asynchronous:true;smooth:false
            x:-5*face.width;y:-face.height;width:base.width;height:base.height
        }
    }
}
