// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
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

    radius:14;subtle:true
    hot:hover.hovered
    focused:slider.visualFocus||toggle.visualFocus
    HoverHandler {id:hover}
    Glyph {
        x:16;anchors.verticalCenter:heading.verticalCenter
        text:tile.symbol;color:tile.accent;font.pixelSize:20
    }
    KumareText {
        id:heading; property QtObject motionheading: KumareMotion { target:heading; dx:0; dy:0; zoom:0; lag:0; hot:hover.hovered; shift:3 }
        x:42;y:tile.binary?(parent.height-height)/2:parent.height*0.16
        width:(tile.binary?toggle.x:readout.x)-x-8
        text:tile.title;font.pixelSize:14
    }
    KumareText {
        id:readout; property QtObject motionreadout: KumareMotion { target:readout; dx:0; dy:0; zoom:0; lag:0; watch:tile.selected };visible:!tile.binary
        anchors.right:parent.right;anchors.rightMargin:17;anchors.verticalCenter:heading.verticalCenter
        text:tile.display;font.pixelSize:14;color:tile.accent
    }
    QQ.AbstractButton {
        id:toggle; property QtObject motiontoggle: KumareMotion { target:toggle; dx:0; dy:0; zoom:0; lag:0; watch:tile.selected };visible:tile.binary
        width:52;height:40;anchors.right:parent.right;anchors.rightMargin:13;anchors.verticalCenter:parent.verticalCenter
        enabled:!tile.saving
        Accessible.name:tile.title;Accessible.role:Accessible.CheckBox;Accessible.checked:tile.selected===1
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        background:Item {
            Rectangle {
                anchors.centerIn:parent;width:46;height:26;radius:13
                scale:toggle.pressed?.91:toggle.hovered?1.06:1
                Behavior on scale {NumberAnimation {duration:180;easing.type:Easing.OutBack}}
                color:tile.selected===1?tile.accent:"#454545"
                Behavior on color {ColorAnimation {duration:175}}
                Rectangle {
                    anchors.verticalCenter:parent.verticalCenter;width:toggle.pressed?25:20;height:20;radius:10
                    x:tile.selected===1?parent.width-width-3:3;
                    Behavior on width {NumberAnimation {duration:130;easing.type:Easing.OutCubic}}
                    color:tile.selected===1?"#111111":"#dddddd"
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
            width:slider.availableWidth;height:4;radius:2;color:Qt.alpha(Qt.tint("#0b0b0e",Qt.alpha(Window.window?.accent || "white",0.19)),0.94)
            Rectangle {width:parent.width*slider.visualPosition;height:4;radius:2;color:tile.accent}
        }
        handle:Rectangle {
            x:slider.leftPadding+slider.visualPosition*(slider.availableWidth-width)
            y:(slider.height-height)/2;width:14;height:14;radius:7;color:tile.accent
            Rectangle {
                anchors.centerIn:parent;width:28;height:28;radius:14;color:tile.accent
                opacity:slider.pressed?.22:slider.hovered || slider.visualFocus?.12:0
                Behavior on opacity {NumberAnimation {duration:150}}
            }
            scale:slider.pressed?1.32:slider.hovered?1.15:1
            Behavior on scale {NumberAnimation {duration:120}}
        }
    }
}
