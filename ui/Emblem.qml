// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

Rectangle {
    radius:width*0.215
    color:"black"
    MonoCanvas {
        anchors.centerIn:parent
        width:parent.width*0.84;height:width
        source:"art/kumare.png"
        onPaint: {
            const c=getContext("2d")
            c.reset()
            if(texture) c.drawImage(texture,0,0,width,height)
        }
    }
}
