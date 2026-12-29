// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ
QQ.AbstractButton {
    id:b; property QtObject motionb: KumareMotion { target:b; dx:0; dy:0; zoom:0; lag:0; watch:b.active }
    property url iconSource:""
    property string iconName: ""
    readonly property color accent:Window.window?.accent || "#eeeeee"
    property bool brand: false
    property bool plain: false
    property bool active: false
    property string tip: ""
    property int iconSize: 22
    property int size: 15
    property color ink: brand ? "#101010" : "#f6f6f8"
    implicitWidth: inner.implicitWidth + (text ? 32 : 16)
    implicitHeight: 40
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: text || tip
    Hint { visible: b.hovered && b.tip!=="" && !b.pressed; text: b.tip }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    opacity: enabled ? 1 : 0.6
    Behavior on ink {ColorAnimation {duration:165}}
    Behavior on opacity {NumberAnimation {duration:165}}
    scale: pressed ? 1-Math.min(.085,5/Math.max(1,width)) : hovered && enabled ? 1+Math.min(.035,2/Math.max(1,width)) : 1
    Behavior on scale {
        NumberAnimation {duration:b.pressed?75:245;easing.type:b.pressed?Easing.OutQuad:Easing.OutBack;easing.overshoot:1.15}
    }
    transform:Translate {
        y:b.pressed?1:b.enabled && b.hovered?-1:0
        Behavior on y {NumberAnimation {duration:145;easing.type:Easing.OutCubic}}
    }
    background: LiquidGlass {
        branded:b.brand;emphasized:b.active;hot:b.hovered;down:b.pressed;focused:b.visualFocus
        subtle:b.plain
        opacity:b.plain && !b.active && !b.visualFocus && !b.hovered ? 0 : 1
        Behavior on opacity {NumberAnimation {duration:130}}
    }
    contentItem: Item {
        Row {
            id: inner
            anchors.centerIn: parent
            spacing: 9
            Image {
                visible:b.iconSource.toString()!=="";source:b.iconSource
                width:b.iconSize;height:width;anchors.verticalCenter:parent.verticalCenter
                fillMode:Image.PreserveAspectFit;mipmap:true;smooth:true;antialiasing:true
            }
            Glyph {
                width:b.iconSize; height:b.iconSize; scale:b.pressed?.94:b.hovered?1.06:1
                Behavior on scale {NumberAnimation {duration:210;easing.type:Easing.OutBack}}
                visible: !!b.iconName; text: b.iconName; font.pixelSize: b.iconSize; color: b.ink; anchors.verticalCenter: parent.verticalCenter }
            KumareText { visible: !!b.text; text: b.text; font.pixelSize: b.size; font.letterSpacing: .12; font.weight: Font.DemiBold; color:b.ink; anchors.verticalCenter:parent.verticalCenter }
        }
    }
}
