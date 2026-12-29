// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

// The sign-in form keeps its own cached surface beside the animated panorama.
Canvas {
    id: glass
    readonly property real split: Math.round(Math.min(width * 0.54, 680))
    onVisibleChanged:if (visible) requestPaint()
    onWidthChanged:requestPaint()
    onHeightChanged:requestPaint()
    property color tint:"white"
    onTintChanged:requestPaint()
    property real corner: 36
    onCornerChanged: requestPaint()
    onPaint: {
        if (!visible) return
        const c = getContext("2d")
        c.reset()
        c.beginPath()
        c.roundedRect(0,0,width,height,corner,corner)
        c.clip()
        c.beginPath()
        c.rect(0,0,split,height)
        c.clip()
        c.fillStyle="#000000"
        c.fillRect(0,0,width,height)
        function haze(x,y,r,ink) {
            const light=c.createRadialGradient(x,y,0,x,y,r)
            light.addColorStop(0,ink)
            light.addColorStop(1,"rgba(0,0,0,0)")
            c.fillStyle=light
            c.fillRect(0,0,split,height)
        }
        haze(split*0.16,0,split*0.61,"#0b0b0b")
        haze(split*0.94,height*0.14,split*0.46,"#0b0b0b")
        haze(split*0.39,height*0.56,split*0.56,"#050505")
        haze(0,height*0.79,split*0.46,"#030303")
        haze(split*0.8,height*1.04,split*0.45,"#0a0a0a")
        if(tint.hsvSaturation>0)haze(split*.28,0,split*.96,Qt.alpha(tint,.07))
    }
}
