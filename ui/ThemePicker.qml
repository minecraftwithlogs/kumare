// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

QQ.Popup {
    id:themes
    required property var launcher
    readonly property bool en:launcher.english
    property int chosen:0
    property real hue:0
    property real saturation:0
    property real brightness:1
    property color draft:"#abc7ff"
    property alias hexField:hex
    readonly property bool valid:/^#?[a-fA-F0-9]{6}$/.test(hex.text)
    readonly property var names:en?["Ice","Rose","Sky","Violet","Mint","Amber","Coral","Lime","Teal","Orchid","Gold","Silver"]:["Lód","Róż","Błękit","Fiolet","Mięta","Bursztyn","Koral","Limonka","Turkus","Orchidea","Złoto","Srebro"]
    width:420;height:464;padding:24
    x:Math.round((parent.width-width)/2);y:Math.round((parent.height-height)/2)
    modal:true;focus:true
    QQ.Overlay.modal:Rectangle {color:"#48040810";radius:themes.launcher.corner}
    background:Rectangle {radius:24;color:"#111622"}
    function loadTone(value,index,writeHex) {
        draft=value
        chosen=index
        if(draft.hsvHue>=0)hue=draft.hsvHue
        saturation=draft.hsvSaturation
        brightness=draft.hsvValue
        if(writeHex)hex.text=String(draft).toUpperCase()
    }
    function updateColor(){
        chosen=-1
        draft=Qt.hsva(hue,saturation,brightness,1)
        hex.text=String(draft).toUpperCase()
    }
    function applyColor(){
        if(!valid)return
        if(chosen<0)launcher.effects.customColor=String(draft)
        launcher.setTheme(chosen)
        close()
    }
    onAboutToShow:loadTone(launcher.savedColor,launcher.effects.theme,true)
    enter:Transition {
        NumberAnimation {property:"opacity";from:0;to:1;duration:150}
        NumberAnimation {property:"scale";from:.965;to:1;duration:205;easing.type:Easing.OutCubic}
    }
    exit:Transition {NumberAnimation{property:"opacity";to:0;duration:110}}
    contentItem:Item {
        KumareText {text:themes.en?"Launcher color":"Kolor launchera";font.pixelSize:21;font.bold:true;height:34}
        KumareButton {anchors.right:parent.right;width:34;height:34;plain:true;iconName:"close";onClicked:themes.close();tip:themes.en?"Cancel":"Anuluj"}
        Row {
            y:53;spacing:4
            Repeater {
                model:themes.names
                QQ.AbstractButton {
                    id:item
                    required property int index
                    required property string modelData
                    width:27;height:30;hoverEnabled:true
                    Accessible.name:modelData
                    HoverHandler {cursorShape:Qt.PointingHandCursor}
                    Hint {visible:item.hovered;text:item.modelData}
                    background:Item {}
                    contentItem:Item {
                        Rectangle {
                            anchors.centerIn:parent;width:23;height:23;radius:12;color:themes.launcher.tones[item.index]
                            scale:item.hovered||item.visualFocus?1.14:1
                            Behavior on scale {NumberAnimation{duration:140}}
                            Glyph {anchors.centerIn:parent;text:"check";visible:item.index===themes.chosen;color:"#090d16";font.pixelSize:17}
                        }
                    }
                    onClicked:{themes.loadTone(themes.launcher.tones[index],index,true);themes.launcher.cue(3)}
                }
            }
        }
        Rectangle {
            id:square;y:105;width:parent.width;height:144;radius:12
            gradient:Gradient {orientation:Gradient.Horizontal;GradientStop{position:0;color:"white"} GradientStop{position:1;color:Qt.hsva(themes.hue,1,1,1)}}
            Rectangle {anchors.fill:parent;radius:12;gradient:Gradient{GradientStop{position:0;color:"transparent"} GradientStop{position:1;color:"black"}}}
            Rectangle {
                x:7+(parent.width-14)*themes.saturation-width/2;y:7+(parent.height-14)*(1-themes.brightness)-height/2
                width:16;height:16;radius:8;color:themes.draft;border.width:2;border.color:"white"
                Rectangle {anchors.fill:parent;anchors.margins:-1;radius:9;color:"transparent";border.color:"#75000000"}
            }
            MouseArea {
                anchors.fill:parent;cursorShape:Qt.CrossCursor
                function pick(mx,my){
                    themes.saturation=Math.max(0,Math.min(1,(mx-7)/(width-14)))
                    themes.brightness=Math.max(0,Math.min(1,1-(my-7)/(height-14)))
                    themes.updateColor()
                }
                onPressed:mouse=>pick(mouse.x,mouse.y)
                onPositionChanged:mouse=>{if(pressed)pick(mouse.x,mouse.y)}
            }
        }
        QQ.Slider {
            id:rainbow;y:257;width:parent.width;height:33;padding:0;value:themes.hue;to:1
            Accessible.name:themes.en?"Hue":"Odcień"
            onMoved:{themes.hue=value;themes.updateColor()}
            background:Rectangle {
                y:12;width:parent.width;height:10;radius:5
                gradient:Gradient {orientation:Gradient.Horizontal
                    GradientStop{position:0;color:"#ff0000"} GradientStop{position:1/6;color:"#ffff00"}
                    GradientStop{position:2/6;color:"#00ff00"} GradientStop{position:.5;color:"#00ffff"}
                    GradientStop{position:4/6;color:"#0000ff"} GradientStop{position:5/6;color:"#ff00ff"}
                    GradientStop{position:1;color:"#ff0000"}}
            }
            handle:Rectangle {x:rainbow.visualPosition*(rainbow.width-width);y:7;width:20;height:20;radius:10;color:Qt.hsva(themes.hue,1,1,1);border.width:3;border.color:"white"}
        }
        Rectangle {
            y:304;width:parent.width;height:48;radius:12;color:"#202838"
            Rectangle {x:12;y:10;width:28;height:28;radius:8;color:themes.draft}
            QQ.TextField {
                id:hex;x:50;height:48;width:155;background:Item {} font.family:"Consolas";font.pixelSize:17;selectByMouse:true
                color:themes.valid?"white":"#ff9595";Accessible.name:"HEX";maximumLength:8
                onTextEdited:if(themes.valid)themes.loadTone(text.startsWith("#")?text:"#"+text,-1,false)
                onAccepted:themes.applyColor()
            }
            KumareText {anchors.right:parent.right;anchors.rightMargin:15;height:48;font.pixelSize:12;color:themes.valid?"#bac5da":"#ff9595";text:themes.valid?"HEX":"#RRGGBB"}
        }
        KumareButton {y:370;height:44;plain:true;size:13;text:themes.en?"Default":"Domyślny";onClicked:themes.loadTone(themes.launcher.tones[0],0,true)}
        KumareButton {y:370;x:110;height:44;width:96;plain:true;size:13;text:themes.en?"Custom":"Własny";tip:themes.en?"Last custom color":"Ostatni własny kolor";onClicked:themes.loadTone(themes.launcher.effects.customColor,-1,true)}
        KumareButton {y:370;anchors.right:parent.right;width:146;height:44;brand:true;enabled:themes.valid;text:themes.en?"Apply":"Zastosuj";onClicked:themes.applyColor()}
    }
}

