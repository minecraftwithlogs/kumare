// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

Item {
    id:nav
    required property var launcher
    readonly property bool english: launcher.english
    Rectangle {
        anchors.right:parent.right;width:1;height:parent.height;color:"#1b1b1b"
    }
    MouseArea {anchors.fill:parent;onPressed:launcher.startSystemMove()}
    Image {
        anchors.horizontalCenter:parent.horizontalCenter
        y:11; width:40; height:40
        source:"art/peak.png"
        fillMode:Image.PreserveAspectFit
        mipmap:true; smooth:true; antialiasing:true
    }
    Rectangle {
        id:marker
        readonly property int row:[0,3,1,5,4,2].indexOf(launcher.page)
        visible:row>=0
        anchors.horizontalCenter:parent.horizontalCenter
        width:42;height:42;radius:15;antialiasing:true
        y:pages.y+Math.max(0,row)*50+2
        color:Qt.alpha(launcher.accent,.13)
        Behavior on y {enabled:nav.visible && launcher.animate;NumberAnimation {duration:255;easing.type:Easing.OutCubic}}
        Rectangle {
            x:-15;anchors.verticalCenter:parent.verticalCenter;width:3;height:20;radius:1.5;color:launcher.accent
        }
    }
    component Tool: QQ.AbstractButton {
        id:tool; property QtObject motiontool: KumareMotion { target:tool; dx:0; dy:0; zoom:0; lag:0; hot:tool.hovered; shift:2; watch:tool.lit }
        property string symbol
        property int destination:-1
        readonly property bool lit:destination>=0 && launcher.page===destination
        width:nav.width;height:46
        onClicked:if(destination>=0)launcher.navigate(destination)
        hoverEnabled:true;focusPolicy:Qt.StrongFocus
        Accessible.name:text
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        Hint {visible:tool.hovered;text:tool.text}
        background:Item {
            LiquidGlass {
                anchors.centerIn:parent;width:42;height:42;radius:15
                subtle:true
                hot:tool.hovered;down:tool.pressed;focused:tool.visualFocus
            }
        }
        contentItem:Glyph {
            scale:tool.pressed?.83:tool.hovered?1.13:1
            rotation:tool.hovered && tool.symbol==="settings"?38:0
            Behavior on rotation {NumberAnimation {duration:320;easing.type:Easing.OutCubic}}
            Behavior on scale {NumberAnimation {duration:200;easing.type:Easing.OutBack}}
            Behavior on color {ColorAnimation {duration:165}}
            text:tool.symbol;font.pixelSize:24
            font.variableAxes:({"FILL":tool.lit?1:0,"wght":tool.lit?520:440,"opsz":24})
            color:tool.lit?launcher.accent:tool.hovered?"white":"#c3c4ce"
        }
    }
    Column {
        id:pages
        y:66;spacing:4
        Tool {symbol:"home";text:nav.english?"Home":"Start";destination:0}
        Tool {symbol:"settings";text:nav.english?"Settings":"Ustawienia";destination:3}
        Tool {symbol:"person";text:nav.english?"Account":"Konto";destination:1}
        Tool {symbol:"storefront";text:nav.english?"Mod store (Ctrl+S)":"Sklep z modami (Ctrl+S)";destination:5}
        Tool {symbol:"extension";text:nav.english?"Mods":"Mody";destination:4}
        Tool {symbol:"terminal";text:nav.english?"Live logs (Ctrl+L)":"Logi na żywo (Ctrl+L)";destination:2}
    }
    Tool {
        y:parent.height-108
        symbol:launcher.sound?"volume_up":"volume_off"
        text:launcher.sound?(nav.english?"Mute menu sounds":"Wycisz dźwięki menu"):(nav.english?"Enable menu sounds":"Włącz dźwięki menu")
        onClicked:{launcher.sound=!launcher.sound;launcher.tap()}
    }
    Tool {
        id:language
        y:parent.height-58;symbol:""
        text:nav.english?"Zmień język menu na polski":"Switch menu to English"
        onClicked:{launcher.english=!launcher.english;launcher.tap()}
        KumareText {
            anchors.centerIn:parent
            text:nav.english?"EN":"PL"
            font.pixelSize:13;font.letterSpacing:1.2;font.weight:Font.Bold
        }
    }
}
