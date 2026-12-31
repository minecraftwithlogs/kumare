// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

Item {
    id:panel
    required property var launcher
    readonly property bool en:launcher.english
    property alias verify:repair
    implicitHeight:summary.height+memory.height+68+(core.visible?62:0)
    Item {
        id:core; property QtObject motioncore: KumareMotion { target:core; dx:0; dy:12; zoom:0; lag:120;  };y:memory.y+memory.height+64;width:parent.width;height:54
        visible:launcher.menuSupported && ["kumare","fabric"].includes(launcher.picked.loader)
        Column {
            anchors.verticalCenter:parent.verticalCenter
            KumareText {text:panel.en?"Kumare menu":"Menu Kumare";font.pixelSize:14}
            KumareText {text:panel.en?"Intro, backgrounds and in-game menus":"Intro, tapety i menu w grze";font.pixelSize:11;color:"#a2a4ad"}
        }
        Row {
            anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter;spacing:9
            KumareButton {text:panel.en?"Store":"Sklep";iconName:"storefront";size:13;onClicked:launcher.navigate(5)}
            KumareButton {objectName:"toggleKumare";width:140;size:13;brand:launcher.coreOn
                text:launcher.coreOn?(panel.en?"Enabled":"Włączone"):(panel.en?"Disabled":"Wyłączone")
                iconName:launcher.coreOn?"toggle_on":"toggle_off";iconSize:25
                enabled:!launcher.busy&&!launcher.inGame
                onClicked:launcher.call("core-toggle",[launcher.game,!launcher.coreOn])}
        }
    }
    Item {
        id:summary; property QtObject motionsummary: KumareMotion { target:summary; dx:-12; dy:0; zoom:0; lag:40;  };width:parent.width;height:56
        Column {
            x:0;anchors.verticalCenter:parent.verticalCenter;width:actions.x-x-10
            KumareText {
                width:parent.width;font.pixelSize:16;font.weight:Font.DemiBold
                text:launcher.picked.custom?launcher.picked.title:"Minecraft"
            }
            KumareText {text:launcher.version+"  ·  "+(launcher.picked.vanilla?"Vanilla":launcher.picked.loader==="forge"?"Forge "+launcher.picked.forge:"Fabric")+"  ·  Java "+(launcher.picked.major||"");color:"#bfbfbf";font.pixelSize:13}
        }
        Row {
            id:actions; property QtObject motionactions: KumareMotion { target:actions; dx:9; dy:0; zoom:0; lag:85;  };anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter;spacing:7
            KumareButton {
                plain:true;iconName:"edit";tip:panel.en?"Edit profile":"Edytuj profil"
                visible:!!launcher.picked.custom;enabled:!launcher.busy
                onClicked:launcher.editProfile(launcher.picked)
            }
            KumareButton {
                plain:true;iconName:"folder_open";tip:panel.en?"Profile folder":"Folder profilu"
                enabled:!!launcher.folderUrl;onClicked:Qt.openUrlExternally(launcher.folderUrl)
            }
            KumareButton {
                id:repair;size:13;height:36;anchors.verticalCenter:parent.verticalCenter
                text:launcher.task==="verify"?(panel.en?"Checking…":"Sprawdzam…"):(panel.en?"Verify and repair":"Sprawdź i napraw")
                enabled:!launcher.busy&&!launcher.inGame
                onClicked:launcher.call("verify")
            }
        }
    }
    Item {
        width:parent.width;height:52;y:memory.y+memory.height+4
        Column {
            anchors.verticalCenter:parent.verticalCenter
            KumareText {text:panel.en?"Java garbage collector":"Zarządzanie pamięcią Java";font.pixelSize:14}
            KumareText {
                font.pixelSize:11;color:"#a2a4ad"
                text:launcher.heapGB<8?(panel.en?"ZGC needs an 8 GB limit in Kumare":"ZGC w Kumare wymaga limitu 8 GB"):
                    (panel.en?"Applies on next launch":"Od następnego uruchomienia gry")
            }
        }
        Row {
            anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter;spacing:6
            enabled:!launcher.busy
            KumareButton {text:"G1";width:92;size:13;brand:!launcher.zgc
                onClicked:launcher.call("settings",[launcher.game,launcher.memory,false])}
            KumareButton {text:"ZGC";width:92;size:13;brand:launcher.zgc
                enabled:launcher.heapGB>=8
                tip:panel.en?"Returns idle heap memory after 120 seconds":"Zwalnia nieużywaną pamięć sterty po 120 sekundach"
                onClicked:launcher.call("settings",[launcher.game,launcher.memory,true])}
        }
    }
    Item {
        id:memory; property QtObject motionmemory: KumareMotion { target:memory; dx:0; dy:10; zoom:0; lag:95;  };y:summary.height+10;width:parent.width;height:54
        Column {
            anchors.verticalCenter:parent.verticalCenter
            KumareText {font.pixelSize:14;text:panel.en?"RAM limit":"Limit pamięci RAM"}
            KumareText {
                font.pixelSize:11;color:"#a2a4ad"
                text:launcher.memory>launcher.presetMax?(panel.en?"Above half of system RAM":"Ponad połowa RAM komputera"):("Auto · "+(launcher.autoMiB/1024)+" GB")
            }
        }
        MemoryPicker {
            width:Math.min(480,parent.width-230);anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter
            enabled:!launcher.busy;maxGB:launcher.presetMax;current:launcher.memory
            onSelected:gb=>launcher.call("settings",[launcher.game,gb])
        }
    }
}
