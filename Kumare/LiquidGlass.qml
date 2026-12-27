import QtQuick

Rectangle {
    id: pane
    readonly property color glassAccent: Window.window?.accent || "#eeeeee"
    property bool hot: false
    property bool down: false
    property bool focused: false
    property bool branded: false
    property bool emphasized: false
    property bool denseGlass: false
    property bool subtle: false
    readonly property var texture: Window.window?.glassTexture
    property real light: down ? .21 : focused ? .16 : hot ? .10 : 0
    Behavior on light { NumberAnimation { duration: 190; easing.type:Easing.OutCubic } }
    HoverHandler {id:glint;blocking:false;enabled:pane.hot && !pane.denseGlass}
    property real highlight:glint.hovered?Math.max(.19,Math.min(.81,glint.point.position.x/Math.max(1,width))):.5
    Behavior on highlight {SmoothedAnimation {velocity:4;duration:180}}
    property real reflection:hot && !down ? (branded?.28:.12) : 0
    Behavior on reflection {NumberAnimation {duration:230;easing.type:Easing.OutCubic}}
    radius: 14
    color: "transparent"
    ShaderEffect {
        anchors.fill: parent
        visible: !!pane.texture && GraphicsInfo.api!==GraphicsInfo.Software
        property var backdrop: pane.texture || null
        property real rounding: pane.radius
        property vector2d extent: Qt.vector2d(width,height)
        property vector2d canvasSize: Qt.vector2d(Math.max(1,backdrop?.width||1),Math.max(1,backdrop?.height||1))
        property vector2d origin: {
            if (!visible || !backdrop?.sourceItem) return Qt.vector2d(0,0)
            // Track layout changes, including moving parents and scrolling lists.
            let px=0, py=0
            for (let item=pane;item;item=item.parent) {px+=item.x;py+=item.y}
            for (let src=backdrop.sourceItem;src;src=src.parent) {px-=src.x;py-=src.y}
            return Qt.vector2d(px,py)
        }
        fragmentShader: "art/silk/glass.frag.qsb"
    }
    Rectangle {
        anchors.fill:parent;radius:pane.radius
        color:pane.branded?Qt.alpha(pane.glassAccent,.94):pane.denseGlass?"#eb101016":"#ac101018"
        Behavior on color {ColorAnimation {duration:190}}
    }
    Rectangle {
        anchors.fill:parent;radius:pane.radius
        gradient:Gradient {
            GradientStop {position:0;color:Qt.alpha("white",pane.branded?.42+pane.light:.105+pane.light)}
            GradientStop {position:.46;color:Qt.alpha(pane.glassAccent,(pane.emphasized?.17:pane.subtle?.015:.045)+pane.light)}
            GradientStop {position:1;color:Qt.alpha(pane.branded?"black":pane.glassAccent,pane.branded?Math.max(0,.07-pane.light):.07+pane.light)}
        }
    }
    Rectangle {
        anchors.fill:parent;radius:pane.radius
        opacity:pane.reflection;visible:opacity>0
        gradient:Gradient {
            orientation:Gradient.Horizontal
            GradientStop {position:0;color:"#00ffffff"}
            GradientStop {position:pane.highlight-.18;color:"#08ffffff"}
            GradientStop {position:pane.highlight;color:"white"}
            GradientStop {position:pane.highlight+.18;color:"#08ffffff"}
            GradientStop {position:1;color:"#00ffffff"}
        }
    }
}
