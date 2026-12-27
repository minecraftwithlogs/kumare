import QtQuick

Item {
    id: silk
    required property var launcher
    property bool sidePanel: false
    property real corner: 24
    readonly property int style: Math.max(0,Math.min(5,launcher.effects.wallpaper))
    readonly property bool software: GraphicsInfo.api===GraphicsInfo.Software || surface.status===ShaderEffect.Error
    property real seconds: 1.5
    property real dx: 0
    property real dy: 0
    HoverHandler {id: hover}
    FrameAnimation {
        running: silk.visible && silk.launcher.animate && !silk.software
        onTriggered: {
            const dt=Math.min(.05,frameTime)
            const f=1-Math.exp(-7*dt)
            const pt=hover.point.position
            silk.dx+=f*((hover.hovered?(pt.x-silk.width/2)/Math.max(1,silk.height):0)-silk.dx)
            silk.dy+=f*((hover.hovered?pt.y/Math.max(1,silk.height)-.5:0)-silk.dy)
            silk.seconds=(silk.seconds+dt)%32
        }
    }
    Timer {
        interval:50;repeat:true
        running:silk.software && silk.visible && silk.launcher.animate
        onTriggered:silk.seconds=(silk.seconds+.05)%32
    }
    ShaderEffect {
        id:surface
        anchors.fill:parent
        visible:!silk.software
        property color accent:silk.launcher.accent
        property real phase: silk.seconds*Math.PI/16
        property real angle: [-.628,0,.838,1.571,-.995,.384][silk.style]
        property real style: silk.style
        property vector2d resolution: Qt.vector2d(width,Math.max(1,height))
        property vector2d pointer: Qt.vector2d(silk.dx,silk.dy)
        property real corner: silk.corner
        property real sidePanel: silk.sidePanel?1:0
        fragmentShader:"art/silk/silk.frag.qsb"
    }
    Loader {
        anchors.fill:parent
        active:silk.software && silk.visible
        sourceComponent:Cover {
            tint:silk.launcher.accent
            drift:silk.seconds*Math.PI/16
            imageX:(width-imageWidth)*.5
            imageY:(height-imageHeight)*.5
            unit:1;recess:false;corner:silk.corner;sidePanel:silk.sidePanel
            source:Qt.resolvedUrl("art/silk/"+silk.style+".webp")
        }
    }
    Label {
        id:signature
        anchors.centerIn:parent
        text:"kumare"
        readonly property int lettering:Math.round(Math.min(silk.width*(silk.sidePanel?.207:.135),silk.height*.38,176))
        font.weight:Font.Bold
        font.pixelSize:lettering
        font.letterSpacing:-lettering*.055
        color:Qt.tint("white",Qt.alpha(silk.launcher.accent,.32))
        style:Text.Raised
        styleColor:"#49000000"
        Reveal {target:signature;delay:50;distance:12}
        scale:1+.009*Math.sin(silk.seconds*Math.PI/4)
    }
}
