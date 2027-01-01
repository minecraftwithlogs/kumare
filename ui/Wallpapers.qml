// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

Grid {
    id:grid
    required property var launcher
    property bool inView:true
    readonly property bool playing:visible && inView && launcher.animate
    columns:3;spacing:14
    Repeater {
        model:6
        QQ.AbstractButton {
            id:tile
            readonly property string title:["Liquid","Vortex","Ripple","Silk","Bloom","Weave"][index]
            objectName:"wallpaper-"+index
            required property int index
            readonly property bool previewing:(hovered || visualFocus) && grid.launcher.animate
            width:(grid.width-2*grid.spacing)/3
            height:(grid.height-grid.spacing)/2
            hoverEnabled:true;focusPolicy:Qt.StrongFocus
            checked:grid.launcher.effects.wallpaper===index
            Accessible.name:(grid.launcher.english?"Wallpaper ":"Tapeta ")+(index+1)
            Accessible.checked:checked
            scale:pressed?.965:hovered?1.02:1
            Behavior on scale {NumberAnimation {duration:220;easing.type:Easing.OutCubic}}
            onClicked:{
                grid.launcher.effects.wallpaper=index
                grid.launcher.effects.sync()
                grid.launcher.tap()
            }
            HoverHandler {cursorShape:Qt.PointingHandCursor}
            background:LiquidGlass {
                radius:12;hot:tile.hovered;down:tile.pressed;focused:tile.visualFocus;emphasized:tile.checked
            }
            contentItem:Item {
                Item {
                    anchors.fill:parent;anchors.margins:7;clip:true
                    Image {
                        anchors.fill:parent
                        source:tile.index===0?Qt.resolvedUrl("art/ink.png"):Qt.resolvedUrl("art/silk/"+tile.index+".webp")
                        sourceSize.width:640;asynchronous:true
                        fillMode:Image.PreserveAspectCrop
                        scale:tile.previewing?1.12:1.06
                        transform:Translate { SequentialAnimation on x {
                            running:grid.playing && GraphicsInfo.api===GraphicsInfo.Software
                            loops:Animation.Infinite
                            NumberAnimation {from:-5;to:5;duration:2400+tile.index*170;easing.type:Easing.InOutSine}
                            NumberAnimation {to:-5;duration:2400+tile.index*170;easing.type:Easing.InOutSine}
                        }}
                        Behavior on scale {NumberAnimation {duration:420;easing.type:Easing.OutCubic}}
                    }
                    Rectangle {
                        anchors.fill:parent
                        color:Qt.alpha(grid.launcher.accent,.13)
                    }
                    Loader {
                        anchors.fill:parent
                        opacity:grid.inView && grid.visible && GraphicsInfo.api!==GraphicsInfo.Software?1:0
                        Behavior on opacity {NumberAnimation {duration:310;easing.type:Easing.InOutSine}}
                        active:opacity>0
                        scale:tile.previewing?1.07:1
                        Behavior on scale {NumberAnimation {duration:380;easing.type:Easing.OutCubic}}
                        sourceComponent:Silk {
                            launcher:grid.launcher;style:tile.index;preview:true;corner:0
                        }
                    }
                    Rectangle {
                        visible:true
                        x:9;y:9;width:nameLabel.implicitWidth+20;height:26;radius:10;color:"#ad08090d"
                        KumareText {id:nameLabel;text:tile.title;font.pixelSize:12;anchors.centerIn:parent}
                    }
                    Rectangle {
                        anchors.right:parent.right;anchors.top:parent.top;anchors.margins:9
                        width:28;height:28;radius:14;color:grid.launcher.accent
                        rotation:tile.checked?0:-65
                        Behavior on rotation {NumberAnimation {duration:285;easing.type:Easing.OutCubic}}
                        scale:tile.checked?1:0
                        Behavior on scale {NumberAnimation {duration:225;easing.type:Easing.OutBack}}
                        Glyph {anchors.centerIn:parent;text:"check";font.pixelSize:19;color:"#101014"}
                    }
                }
            }
        }
    }
}
