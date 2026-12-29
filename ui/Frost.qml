// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

// Popups live in the Qt overlay, outside the captured page.
Item {
    id:frost
    property bool modal:false
    property real corner:0
    readonly property var host:Window.window
    readonly property bool accelerated:GraphicsInfo.api!==GraphicsInfo.Software
    readonly property color accent:host?.accent || "#eeeeee"
    readonly property var texture:modal ? capture : host?.frostTexture
    ShaderEffectSource {
        id:capture
        visible:false
        sourceItem:frost.modal && frost.accelerated ? frost.host?.pageContent || null : null
        textureSize:Qt.size(Math.max(1,Math.ceil(frost.width/5)),Math.max(1,Math.ceil(frost.height/5)))
        smooth:true
    }
    ShaderEffect {
        id:effect;anchors.fill:parent
        visible:frost.accelerated && !!frost.texture && (!frost.modal || !!capture.sourceItem) && status!==ShaderEffect.Error
        property var backdrop:frost.texture || null
        property real rounding:frost.corner
        property vector2d extent:Qt.vector2d(width,height)
        property vector2d canvasSize:Qt.vector2d(Math.max(1,frost.host?.width||1),Math.max(1,frost.host?.height||1))
        property vector2d origin:{
            if(frost.modal || !visible)return Qt.vector2d(0,0)
            let px=0,py=0
            for(let item=frost;item;item=item.parent){px+=item.x;py+=item.y}
            return Qt.vector2d(px,py)
        }
        property real overlay:frost.modal?1:0
        property color tint:frost.accent
        fragmentShader:"art/silk/glass.frag.qsb"
    }
    Rectangle {
        anchors.fill:parent;radius:frost.corner
        visible:!effect.visible
        color:frost.modal?"#aa000000":"#080909"
    }
    Rectangle {
        anchors.fill:parent;radius:frost.corner;visible:!frost.modal
        gradient:Gradient {
            GradientStop {position:0;color:"#0affffff"}
            GradientStop {position:.55;color:"#02ffffff"}
            GradientStop {position:1;color:"#39000000"}
        }
    }
    Rectangle {
        anchors.fill:parent;radius:frost.corner;visible:!frost.modal
        gradient:Gradient {
            orientation:Gradient.Horizontal
            GradientStop {position:0;color:Qt.alpha(frost.accent,.052)}
            GradientStop {position:.32;color:"transparent"}
            GradientStop {position:.72;color:"#15000000"}
            GradientStop {position:1;color:Qt.alpha(frost.accent,.028)}
        }
        border.width:1;border.color:"#20ffffff"
    }
}
