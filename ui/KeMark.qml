import QtQuick

Item {
    id: mark
    required property color ink
    implicitWidth: 40
    implicitHeight: width
    onInkChanged: if (art.available) art.requestPaint()
    Canvas {
        id: art
        anchors.centerIn: parent
        width: GraphicsInfo.api===GraphicsInfo.Software ? mark.width : 240; height: width
        scale: mark.width / width
        smooth: true
        layer.enabled: GraphicsInfo.api!==GraphicsInfo.Software; layer.mipmap:true; layer.smooth:true
        onPaint: {
            const c=getContext("2d")
            c.reset()
            c.scale(width/40,height/40)
            c.fillStyle=mark.ink
            c.translate(20,20)
            c.rotate(-.16)
            const lengths=[17,13,16,14,17,12.5,16,14,17,13.5,15.5]
            c.beginPath()
            c.arc(0,0,6.6,0,Math.PI*2)
            c.fill()
            for(let i=0;i<lengths.length;i++) {
                const r=lengths[i]
                c.beginPath()
                c.moveTo(-2.2,-4)
                c.bezierCurveTo(-2.1,-8,-.4,-r+4,1.4,-r+1)
                c.bezierCurveTo(2.8,-r-1.6,6,-r+.1,5.1,-r+2.6)
                c.bezierCurveTo(3.9,-r+5,2.4,-7,2.1,-4)
                c.closePath()
                c.fill()
                c.rotate(2*Math.PI/lengths.length)
            }
        }
    }
}