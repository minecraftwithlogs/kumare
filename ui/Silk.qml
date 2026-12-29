// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

Item {
    id: silk
    required property var launcher
    property bool sidePanel: false
    property real corner: 24
    property bool preview:false
    property int style: Math.max(0,Math.min(5,launcher.effects.wallpaper))
    readonly property bool software: GraphicsInfo.api===GraphicsInfo.Software || surface.status===ShaderEffect.Error
    property real seconds: .75
    property real waveAge:1
    property vector2d waveCenter:Qt.vector2d(0,0)
    TapHandler {
        enabled:!silk.preview && silk.launcher.animate
        onTapped:(point,button)=>{
            silk.waveCenter=Qt.vector2d((point.position.x-silk.width/2)/silk.height,point.position.y/silk.height-.5)
            silk.waveAge=0
        }
    }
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
            silk.seconds=(silk.seconds+dt)%16
            silk.waveAge=Math.min(1,silk.waveAge+dt/.82)
        }
    }
    Timer {
        interval:50;repeat:true
        running:silk.software && silk.visible && silk.launcher.animate
        onTriggered:silk.seconds=(silk.seconds+.05)%16
    }
    ShaderEffect {
        id:surface
        anchors.fill:parent
        visible:!silk.software
        property color accent:silk.launcher.accent
        property real phase: silk.seconds*Math.PI/8
        property vector2d impact:silk.waveCenter
        property real age:silk.waveAge
        property real angle: [-.628,.19,0,.42,-.08,.48][silk.style]
        property real style: silk.style
        property vector2d resolution: Qt.vector2d(width,Math.max(1,height))
        property vector2d pointer: Qt.vector2d(silk.dx,silk.dy)
        property real corner: silk.corner
        property real sidePanel: silk.preview?2:silk.sidePanel?1:0
        fragmentShader:"art/silk/silk.frag.qsb"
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
            source:Qt.resolvedUrl("art/silk/"+silk.style+".webp")
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: silk.corner; antialiasing:true
        color: "#23000000"
        visible: !silk.preview
    }
    FontLoader { id: wordmark; source: "art/fonts/Poppins-Bold.ttf" }
    Item {
        id: signature
        visible: !silk.preview
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -logoSize*.035
        readonly property int logoSize: Math.round(Math.min(silk.width*(silk.sidePanel ? .182 : .115), silk.height*.295, 164))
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
        Repeater {
            model: 20
            delegate: Mark {
                required property int index
                readonly property int offset: index < 10 ? index-10 : index-9
                y: offset*signature.logoSize*.011
                opacity: .048*Math.exp(-offset*offset/40)
            }
        }
        Row {
            id:editionTag
            visible:silk.sidePanel
            anchors.horizontalCenter:parent.horizontalCenter
            y:signature.height*.83
            spacing:12
            Rectangle {width:32;height:1;anchors.verticalCenter:parent.verticalCenter;color:Qt.alpha(silk.launcher.accent,.55)}
            KumareText {
                text:"JAVA EDITION";font.pixelSize:Math.round(signature.logoSize*.15)
                font.weight:Font.DemiBold;font.letterSpacing:3;color:silk.launcher.accent
            }
            Rectangle {width:32;height:1;anchors.verticalCenter:parent.verticalCenter;color:Qt.alpha(silk.launcher.accent,.55)}
            property QtObject intro: KumareMotion { target:editionTag; dy:9; zoom:.13; lag:90; span:420 }
        }
        Rectangle {
            visible:!silk.sidePanel && !silk.preview && opacity>0
            anchors.horizontalCenter:parent.horizontalCenter;y:signature.height*.83
            height:2;radius:1;color:silk.launcher.accent
            width:signature.width*.68*travel
            property real travel:0
            opacity:Math.sin(travel*Math.PI)*.85
            NumberAnimation on travel {
                running:signature.visible && silk.launcher.effects.motionMode!==0 && !silk.sidePanel
                from:0;to:1;duration:silk.launcher.effects.motionMode===2?420:800
                easing.type:Easing.InOutSine
            }
        }
        Mark { id: core; opacity: .92 }
        Reveal { target:signature; delay:50; distance:8 }
    }
}