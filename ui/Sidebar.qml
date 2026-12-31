// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

Item {
    id:nav
    required property var launcher
    readonly property bool wide:width>80
    Rectangle {anchors.fill:parent;color:"#090a0f"}
    readonly property bool english: launcher.english
    MouseArea {anchors.fill:parent;onPressed:launcher.startSystemMove()}
    Image {
        x:nav.wide?14:(nav.width-width)/2
        y:11; width:38; height:40
        source:"art/peak.png"
        fillMode:Image.PreserveAspectFit
        mipmap:true; smooth:true; antialiasing:true
    }
    KumareText {visible:nav.wide;x:57;y:14;text:"kumare";font.weight:Font.Bold;font.letterSpacing:-.9;font.pixelSize:20}
    component Tool: QQ.AbstractButton {
        id:tool; property QtObject motiontool: KumareMotion { target:tool; dx:0; dy:0; zoom:0; lag:0; hot:tool.hovered; shift:2; watch:tool.lit }
        property string idTag:""
        property string symbol
        property int destination:-1
        readonly property bool lit:destination>=0 && launcher.page===destination
        width:nav.width;height:46
        onHoveredChanged:if(hovered&&!lit)launcher.cue(1)
        onClicked:if(destination>=0)launcher.navigate(destination)
        hoverEnabled:true;focusPolicy:Qt.StrongFocus
        Accessible.name:text
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        Hint {visible:tool.hovered&&!nav.wide;text:tool.text}
        background:Item {}
        contentItem:Item {
            KumareText {
                visible:nav.wide;x:56;width:nav.width-66;anchors.verticalCenter:parent.verticalCenter
                text:tool.destination<0?(tool.idTag==="lang"?(nav.english?"Language":"Język"):(nav.english?"Menu sound":"Dźwięk")):(tool.destination===5&&!nav.english?"Sklep modów":tool.text.split(" (")[0])
                font.pixelSize:13;font.weight:tool.lit?Font.DemiBold:Font.Medium
                color:tool.lit||tool.visualFocus?"#c3d1ff":tool.hovered?"white":"#989faf";Behavior on color {ColorAnimation{duration:160}}
            }
            Glyph {
            anchors.verticalCenter:parent.verticalCenter;x:nav.wide?23:(parent.width-width)/2
            scale:tool.pressed?.83:tool.hovered?1.13:1
            rotation:tool.hovered && tool.symbol==="settings"?38:0
            Behavior on rotation {NumberAnimation {duration:320;easing.type:Easing.OutCubic}}
            Behavior on scale {NumberAnimation {duration:200;easing.type:Easing.OutBack}}
            Behavior on color {ColorAnimation {duration:165}}
            text:tool.symbol;font.pixelSize:nav.wide?21:24
            font.variableAxes:({"FILL":tool.lit?1:0,"wght":tool.lit?520:440,"opsz":24})
            color:tool.lit||tool.visualFocus?"#aec0ff":tool.hovered?"white":"#9197a9"
        }
    }
    }
    Column {
        id:pages
        y:78;spacing:4
        Tool {symbol:"home";text:nav.english?"Home":"Start";destination:0}
        Tool {symbol:"storefront";text:nav.english?"Mod store (Ctrl+S)":"Sklep z modami (Ctrl+S)";destination:5}
        Tool {symbol:"extension";text:nav.english?"Mods":"Mody";destination:4}
        Tool {symbol:"terminal";text:nav.english?"Live logs (Ctrl+L)":"Logi na żywo (Ctrl+L)";destination:2}
        Tool {symbol:"monitoring";text:nav.english?"Network":"Sieć";destination:7}
        Tool {symbol:"settings";text:nav.english?"Settings":"Ustawienia";destination:3}
    }
    Tool {
        y:parent.height-170
        symbol:launcher.sound?"volume_up":"volume_off"
        text:launcher.sound?(nav.english?"Mute menu sounds":"Wycisz dźwięki menu"):(nav.english?"Enable menu sounds":"Włącz dźwięki menu")
        onClicked:{launcher.sound=!launcher.sound;launcher.tap()}
    }
    Tool {
        id:language;idTag:"lang"
        y:parent.height-124;symbol:""
        text:nav.english?"Zmień język menu na polski":"Switch menu to English"
        onClicked:{launcher.english=!launcher.english;launcher.tap()}
        KumareText {
            anchors.verticalCenter:parent.verticalCenter;x:nav.wide?23:(parent.width-width)/2
            text:nav.english?"EN":"PL"
            font.pixelSize:13;font.letterSpacing:1.2;font.weight:Font.Bold
        }
    }


    QQ.AbstractButton {
        id:account;x:13;y:parent.height-63;width:parent.width-26;height:52;hoverEnabled:true;focusPolicy:Qt.StrongFocus
        Accessible.name:nav.english?"Account":"Konto"
        onClicked:launcher.navigate(1)
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        Hint {visible:account.hovered;text:account.Accessible.name}
        background:Rectangle {radius:12;color:launcher.page===1?"#29292c":account.hovered||account.visualFocus?"#1b1b1e":"transparent";Behavior on color{ColorAnimation{duration:150}}}
        contentItem:Item {
            PlayerFace {width:32;height:32;x:nav.wide?8:(parent.width-width)/2;anchors.verticalCenter:parent.verticalCenter;player:launcher.player;skin:launcher.accounts.active?"":(launcher.look?.skin||"")}
            Column {
                visible:nav.wide;x:50;width:parent.width-x-4;anchors.verticalCenter:parent.verticalCenter
                KumareText {width:parent.width;elide:Text.ElideRight;text:launcher.player||(nav.english?"Account":"Konto");font.pixelSize:13;font.weight:Font.DemiBold}
                KumareText {width:parent.width;text:launcher.player?(launcher.accounts.active?"Offline":"Premium"):(nav.english?"Signed out":"Wylogowano");font.pixelSize:11;color:"#9b9ba4"}
            }
        }
    }
}
