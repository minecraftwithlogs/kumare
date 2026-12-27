import QtQuick
import QtQuick.Controls as QQ

LiquidGlass {
    id:tile
    readonly property color accent:Window.window?.accent || "white"
    required property string title
    required property string symbol
    required property var choices
    required property string current
    property var labels:[]
    property string suffix:""
    property bool saving:false
    readonly property bool binary:choices.length===2
    readonly property int selected:choices.indexOf(current)
    readonly property int shown:slider.pressed?Math.round(slider.value):selected
    readonly property string display:shown<0?(current||"—"):labels[shown]??(choices[shown]+suffix)
    signal change(string choice)

    radius:16
    hot:hover.hovered
    focused:slider.visualFocus||toggle.visualFocus
    HoverHandler {id:hover}
    Glyph {
        x:16;anchors.verticalCenter:heading.verticalCenter
        text:tile.symbol;color:tile.accent;font.pixelSize:20
    }
    Label {
        id:heading
        x:46;y:tile.binary?(parent.height-height)/2:parent.height*0.16
        width:(tile.binary?toggle.x:readout.x)-x-8
        text:tile.title;font.pixelSize:14;font.weight:Font.DemiBold
    }
    Label {
        id:readout;visible:!tile.binary
        anchors.right:parent.right;anchors.rightMargin:17;anchors.verticalCenter:heading.verticalCenter
        text:tile.display;font.pixelSize:13;color:"#d2d2d2"
    }
    QQ.AbstractButton {
        id:toggle;visible:tile.binary
        width:52;height:40;anchors.right:parent.right;anchors.rightMargin:13;anchors.verticalCenter:parent.verticalCenter
        enabled:!tile.saving
        Accessible.name:tile.title;Accessible.role:Accessible.Switch;Accessible.checked:tile.selected===1
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        background:Item {
            Rectangle {
                anchors.centerIn:parent;width:46;height:26;radius:13
                color:tile.selected===1?tile.accent:"#454545"
                Behavior on color {ColorAnimation {duration:175}}
                Rectangle {
                    anchors.verticalCenter:parent.verticalCenter;width:20;height:width;radius:10
                    x:tile.selected===1?23:3;color:tile.selected===1?"#111111":"#dddddd"
                    Behavior on x {NumberAnimation {duration:190;easing.type:Easing.OutCubic}}
                }
            }
        }
        onClicked:tile.change(tile.choices[tile.selected===1?0:1])
    }
    QQ.Slider {
        id:slider;visible:!tile.binary;wheelEnabled:false
        anchors.left:parent.left;anchors.right:parent.right;anchors.margins:12
        y:parent.height*0.72-height/2;height:32
        from:0;to:Math.max(1,tile.choices.length-1);stepSize:1
        snapMode:QQ.Slider.SnapAlways;live:true
        enabled:!tile.saving && tile.choices.length>1
        Accessible.name:tile.title
        Accessible.description:tile.display
        hoverEnabled:true
        leftPadding:4;rightPadding:4
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        Binding {
            target:slider;property:"value";value:Math.max(0,tile.selected)
            when:!slider.pressed && !tile.saving
            restoreMode:Binding.RestoreNone
        }
        function commit() {
            const choice=tile.choices[Math.round(value)]
            if (choice!==undefined && choice!==tile.current && enabled) tile.change(choice)
        }
        onPressedChanged:if (!pressed) commit()
        onMoved:if (!pressed) commit()
        background:Rectangle {
            x:slider.leftPadding;y:(slider.height-height)/2
            width:slider.availableWidth;height:4;radius:2;color:"#393939"
            Rectangle {width:parent.width*slider.visualPosition;height:4;radius:2;color:tile.accent}
        }
        handle:Rectangle {
            x:slider.leftPadding+slider.visualPosition*(slider.availableWidth-width)
            y:(slider.height-height)/2;width:14;height:14;radius:7;color:tile.accent
            scale:slider.pressed?1.32:slider.hovered?1.15:1
            Behavior on scale {NumberAnimation {duration:120}}
        }
    }
}
