// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

QQ.TextField {
    renderType: TextInput.NativeRendering; font.hintingPreference:Font.PreferVerticalHinting
    id:field; property QtObject motionfield: KumareMotion { target:field; dx:0; dy:0; zoom:0; lag:0; hot:field.activeFocus; grow:.009 }
    required property bool english
    height:42;selectByMouse:true;leftPadding:42;rightPadding:36
    font.family:"Poppins";font.pixelSize:14
    color:"#f4f4f4";placeholderTextColor:"#a7a7a7"
    background:LiquidGlass {
        radius:12;focused:field.activeFocus;hot:field.hovered
        Glyph {x:13;anchors.verticalCenter:parent.verticalCenter;text:"search";color:"#b4b4b4";font.pixelSize:21}
    }
    KumareButton {anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter;visible:!!field.text;plain:true;iconName:"close";iconSize:17;tip:field.english?"Clear":"Wyczyść";onClicked:field.clear()}
}
