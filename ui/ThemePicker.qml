// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

QQ.Popup {
    id: themes
    required property var launcher
    readonly property var names:launcher.english?["Black","Pink","Blue","Violet","Mint","Amber"]:["Czarny","Różowy","Niebieski","Fioletowy","Miętowy","Bursztynowy"]
    width:366;height:244;padding:18
    x:Math.round((parent.width-width)/2);y:Math.round((parent.height-height)/2)
    modal:true;focus:true
    QQ.Overlay.modal:Frost {modal:true;corner:Window.window?.corner || 0}
    background:LiquidGlass {radius:22;denseGlass:true}
    exit:Transition {
        NumberAnimation {property:"scale";to:.966;duration:140;easing.type:Easing.InCubic}
        NumberAnimation {property:"opacity";to:0;duration:135}
    }
    enter:Transition {
        NumberAnimation {property:"scale";from:.92;to:1;duration:240;easing.type:Easing.OutBack}
        NumberAnimation {property:"opacity";from:0;to:1;duration:135}
    }
    contentItem:Item {
        KumareText {x:4;height:34;text:themes.launcher.english?"Launcher theme":"Motyw launchera";font.pixelSize:19;font.weight:Font.DemiBold}
        KumareButton {width:34;height:34;anchors.right:parent.right;iconName:"close";plain:true;tip:themes.launcher.english?"Close":"Zamknij";onClicked:themes.close()}
        Grid {
            y:48;columns:3;spacing:9
            Repeater {
                model:themes.names
                QQ.AbstractButton {
                    id: swatch
                    required property int index
                    required property string modelData
                    property color tone:themes.launcher.tones[index]
                    width:104;height:75;hoverEnabled:true
                    checked:themes.launcher.effects.theme===index
                    Accessible.name:modelData
                    Accessible.checked:checked
                    focusPolicy:Qt.StrongFocus
                    HoverHandler {cursorShape:Qt.PointingHandCursor}
                    scale:pressed?.94:hovered?1.045:1
                    Behavior on scale {NumberAnimation{duration:190;easing.type:Easing.OutBack}}
                    background:LiquidGlass {
                        radius:14;hot:swatch.hovered;focused:swatch.visualFocus;emphasized:swatch.checked

                    }
                    contentItem:Item {
                        Rectangle {
                            anchors.horizontalCenter:parent.horizontalCenter;y:9;width:32;height:32;radius:16
                            color:swatch.index===0?"#090909":swatch.tone
                            Glyph {anchors.centerIn:parent;text:"check";scale:swatch.checked?1:0
                                Behavior on scale {NumberAnimation {duration:260;easing.type:Easing.OutBack}}
                                font.pixelSize:19;color:swatch.index===0?"white":"#101010"}
                        }
                        KumareText {anchors.horizontalCenter:parent.horizontalCenter;y:47;text:swatch.modelData;font.pixelSize:12}
                    }
                    onClicked:themes.launcher.setTheme(index)
                }
            }
        }
    }
}
