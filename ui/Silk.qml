// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

Item {
    id: silk
    required property var launcher
    property bool sidePanel: false
    property bool immersive:false
    property real corner: 24
    property bool preview:false
    property int style: Math.max(0,Math.min(5,launcher.effects.wallpaper))
    readonly property bool software: GraphicsInfo.api===GraphicsInfo.Software || inkSurface.status===ShaderEffect.Error
    property real seconds: .75
    function drop(x,y){if(!preview&&!software&&launcher.animate)inkSurface.drop(x,y)}
    property real dx: 0
    property real dy: 0
    HoverHandler {id: hover}
    FrameAnimation {
        running: silk.visible && silk.launcher.animate && silk.launcher.effects.motionMode!==0 && !silk.software
        onTriggered: {
            const dt=Math.min(.05,frameTime)
            const f=1-Math.exp(-7*dt)
            const pt=hover.point.position
            silk.dx+=f*((hover.hovered?(pt.x-silk.width/2)/Math.max(1,silk.height):0)-silk.dx)
            silk.dy+=f*((hover.hovered?pt.y/Math.max(1,silk.height)-.5:0)-silk.dy)
            silk.seconds+=dt

        }
    }
    Timer {
        interval:50;repeat:true
        running:silk.software && silk.visible && silk.launcher.animate && silk.launcher.effects.motionMode!==0
        onTriggered:silk.seconds=(silk.seconds+.05)%16
    }
    ShaderEffect {
        id:inkSurface
        anchors.fill:parent;visible:!silk.software
        property vector2d pointer:Qt.vector2d(silk.dx,silk.dy)
        property real formIndex:silk.style
        property real seconds:silk.seconds
        property vector4d wave0:Qt.vector4d(0,0,-1,0)
        property vector4d wave1:Qt.vector4d(0,0,-1,0)
        property vector4d wave2:Qt.vector4d(0,0,-1,0)
        property vector4d wave3:Qt.vector4d(0,0,-1,0)
        property vector4d wave4:Qt.vector4d(0,0,-1,0)
        property vector4d wave5:Qt.vector4d(0,0,-1,0)
        function drop(x,y){
            if(motion===0||width<1||height<1)return
            for(let i=0;i<6;i++){
                const name="wave"+i
                if(seconds-this[name].z>=.82){
                    this[name]=Qt.vector4d((x-width*.5)/height,y/height-.5,seconds,1)
                    return
                }
            }
        }
        property color pigment:silk.launcher.rawColor
        property vector2d extent:Qt.vector2d(width,height)
        property real radius:silk.corner
        property real clockAngle:(silk.seconds%16)*Math.PI/8
        property real split:0
        property real motion:silk.launcher.effects.motionMode===0?0:1
        fragmentShader:"art/ink.qsb"
    }
    Loader {
        anchors.fill:parent
        active:silk.software && silk.visible
        sourceComponent:Cover {
            tint:silk.launcher.accent
            drift:silk.seconds*Math.PI/8
            imageX:(width-imageWidth)*.5
            imageY:(height-imageHeight)*.5
            unit:1;recess:false;corner:silk.corner;sidePanel:silk.sidePanel
            source:silk.style===0?Qt.resolvedUrl("art/ink.png"):Qt.resolvedUrl("art/silk/"+silk.style+".webp")
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: silk.corner; antialiasing:true
        color: "#23000000"
        visible: !silk.preview
    }
    Rectangle {
        id:transitionVeil;anchors.fill:parent;radius:silk.corner;opacity:0;color:"#0c0c0f"
        NumberAnimation {id:veil;target:transitionVeil;property:"opacity";from:.68;to:0;duration:350;easing.type:Easing.OutCubic}
    }
    onStyleChanged:if(visible&&!preview&&launcher.animate&&launcher.effects.motionMode!==0)veil.restart()
    FontLoader { id: wordmark; source: "art/fonts/Poppins-Bold.ttf" }
    Item {
        id: signature
        visible: !silk.preview&&!silk.immersive
        anchors.centerIn: parent
        anchors.verticalCenterOffset: silk.dy*13+(silk.launcher.effects.motionMode===0?0:Math.sin(silk.seconds*Math.PI/4)*3)
        anchors.horizontalCenterOffset:silk.dx*12
        readonly property int logoSize: Math.round(Math.min(silk.width*(silk.sidePanel ? .182 : .092), silk.height*.295, 164))
        width: core.implicitWidth
        height: core.implicitHeight
        component Mark: Text {
            text: "kumare"
            font.family: wordmark.name
            renderType: GraphicsInfo.api===GraphicsInfo.Software ? Text.NativeRendering : Text.CurveRendering
            font.weight: Font.Bold
            font.pixelSize: signature.logoSize
            font.letterSpacing: -signature.logoSize*.046
            font.kerning: true
            font.hintingPreference: Font.PreferNoHinting
            color: "#fafafa"
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(1,-.12,0,signature.height*.06,
                                     0,1,0,0, 0,0,1,0, 0,0,0,1)
            }
        }
        
        
        Mark { id: core; opacity: 1 }
        Reveal { target:signature; delay:50; distance:8 }
    }
}