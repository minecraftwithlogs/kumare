// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

Item {
    id:panel
    required property var launcher
    readonly property bool en:launcher.english
    implicitHeight:graphics.height+14+6*68+5*10
    Item {
        id:graphics; property QtObject motiongraphics: KumareMotion { target:graphics; dx:-10; dy:0; zoom:0; lag:90;  };width:parent.width;height:58
        Column {
            anchors.verticalCenter:parent.verticalCenter
            KumareText {font.pixelSize:13;text:panel.en?"Graphics presets":"Tryby grafiki"}
            KumareText {
                font.pixelSize:11;color:"#a2a4ad"
                text:launcher.inGame?(panel.en?"Close the game to change settings":"Zamknij grę, aby zmienić ustawienia"):
                    (panel.en?"Replaces custom graphics settings":"Zastępuje własne ustawienia grafiki")
            }
        }
        Row {
            id:presets; property QtObject motionpresets: KumareMotion { target:presets; dx:10; dy:0; zoom:0; lag:115;  };width:Math.min(480,parent.width-230);anchors.right:parent.right
            anchors.verticalCenter:parent.verticalCenter;spacing:6
            Repeater {
                model:["fast","balanced"]
                KumareButton {
                    id:preset
                    required property string modelData
                    readonly property bool fast:modelData==="fast"
                    width:(presets.width-presets.spacing)/2;height:38
                    iconName:fast?"speed":"balance";enabled:!launcher.busy&&!launcher.inGame
                    text:fast?(panel.en?"Max FPS":"Maks. FPS"):(panel.en?"Balanced":"Balans")
                    contentItem:Item {
                        Glyph {x:13;anchors.verticalCenter:parent.verticalCenter;text:preset.iconName;font.pixelSize:18}
                        KumareText {x:38;anchors.verticalCenter:parent.verticalCenter;text:preset.text;font.pixelSize:13;font.weight:Font.DemiBold}
                        KumareText {
                            anchors.right:parent.right;anchors.rightMargin:15;anchors.verticalCenter:parent.verticalCenter
                            text:(preset.fast?"8":"12")+(panel.en?" chunks":" chunków");font.pixelSize:11;color:"#bcbcbc"
                        }
                    }
                    onClicked:launcher.call("graphics",[modelData])
                }
            }
        }
    }
    property var values:({})
    property var choices:({})
    property string profile:""
    readonly property var options:[
        ["guiScale",(launcher.english?"UI scale":"Skala interfejsu"),"aspect_ratio"],
        ["renderDistance",(launcher.english?"Render distance":"Zasięg widzenia"),"landscape"],
        ["simulationDistance",(launcher.english?"Simulation distance":"Zasięg symulacji"),"grid_view"],
        ["maxFps",(launcher.english?"FPS limit":"Limit FPS"),"speed"],
        ["particles",(launcher.english?"Particles":"Cząsteczki"),"grain",[(launcher.english?"All":"Wszystkie"),(launcher.english?"Reduced":"Mniej"),"Minimum"]],
        ["mipmapLevels",(launcher.english?"Mipmap levels":"Poziom mipmap"),"layers"],
        ["biomeBlendRadius",(launcher.english?"Biome blend":"Mieszanie biomów"),"forest",[(launcher.english?"Off":"Wył."),"3 × 3","5 × 5","7 × 7","9 × 9","11 × 11","13 × 13","15 × 15"]],
        ["entityDistanceScaling",(launcher.english?"Entity distance":"Zasięg obiektów"),"view_in_ar"],
        ["enableVsync",(launcher.english?"VSync":"Synchronizacja pionowa"),"monitor"],
        ["entityShadows",(launcher.english?"Entity shadows":"Cienie obiektów"),"contrast"],
        ["ao",(launcher.english?"Smooth lighting":"Płynne oświetlenie"),"light_mode"]
    ]
    function load() {
        profile=""
        launcher.call("video",[launcher.game])
    }
    function receive(result) {
        profile=result.game
        choices=result.choices
        values=result.video
    }
    function save(key,value) {
        if (profile===launcher.game && !launcher.busy)
            launcher.call("video",[profile,key,value])
    }
    Grid {
        id:grid; property QtObject motiongrid: KumareMotion { target:grid; dx:0; dy:12; zoom:0; lag:135;  }
        y:graphics.height+14;width:parent.width;height:parent.height-y;columns:2;spacing:10
        visible:panel.profile===launcher.game
        Repeater {
            model:panel.options
            OptionTile {
                required property var modelData
                required property int index
                id:optionRow
                Reveal {target:optionRow;delay:35+Math.floor(optionRow.index/2)*28;distance:8}
                readonly property string key:modelData[0]
                objectName:key
                width:(grid.width-grid.spacing)/2;height:(grid.height-5*grid.spacing)/6
                title:modelData[1];symbol:modelData[2]
                choices:panel.choices[key]||[]
                current:panel.values[key]||""
                saving:launcher.busy || launcher.inGame
                labels:key==="guiScale"?choices.map(n=>n==="0"?"Auto":n+"×"):
                       key==="entityDistanceScaling"?choices.map(n=>Math.round(Number(n)*100)+"%"):
                       key==="maxFps"?choices.map(n=>n==="260"?(launcher.english?"Unlimited":"Bez limitu"):n):modelData[3]||[]
                onChange:choice=>panel.save(key,choice)
            }
        }
    }
    KumareText {
        anchors.centerIn:grid;visible:!grid.visible
        text:launcher.busy?(launcher.english?"Loading settings…":"Wczytuję ustawienia…"):(launcher.english?"Could not load profile settings.":"Nie udało się odczytać ustawień profilu.")
    }
}
