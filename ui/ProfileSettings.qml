import QtQuick

Item {
    id:panel
    required property var launcher
    readonly property bool en:launcher.english
    property alias verify:repair
    component Section:LiquidGlass {
        radius:19
    }
    component Heading:Row {
        property string symbol
        property string title
        spacing:8
        Glyph {text:parent.symbol;color:launcher.accent;font.pixelSize:20;anchors.verticalCenter:parent.verticalCenter}
        Label {text:parent.title;font.weight:Font.DemiBold;font.pixelSize:14}
    }
    Section {
        Reveal {target:summary;delay:0;distance:10}
        id:summary;width:parent.width;height:84
        Rectangle {
            x:16;anchors.verticalCenter:parent.verticalCenter;color:Qt.alpha(launcher.accent,.14);radius:13;width:46;height:46
            Glyph {anchors.centerIn:parent;text:"sports_esports";font.pixelSize:26;color:launcher.accent}
        }
        Column {
            x:77;anchors.verticalCenter:parent.verticalCenter;width:actions.x-x-10
            Label {
                width:parent.width;font.pixelSize:17;font.weight:Font.DemiBold
                text:launcher.picked.custom?launcher.picked.title:"Minecraft Java Edition"
            }
            Label {text:launcher.version+"  ·  Fabric  ·  Java "+(launcher.picked.major||"");color:"#bfbfbf";font.pixelSize:13}
        }
        Row {
            id:actions;anchors.right:parent.right;anchors.rightMargin:15;anchors.verticalCenter:parent.verticalCenter;spacing:7
            Action {
                iconName:"edit";tip:panel.en?"Edit profile":"Edytuj profil"
                visible:!!launcher.picked.custom;enabled:!launcher.busy
                onClicked:launcher.editProfile(launcher.picked)
            }
            Action {
                iconName:"folder_open";tip:panel.en?"Profile folder":"Folder profilu"
                enabled:!!launcher.folderUrl;onClicked:Qt.openUrlExternally(launcher.folderUrl)
            }
            Action {
                id:repair;iconName:"verified";size:13
                text:launcher.task==="verify"?(panel.en?"Checking…":"Sprawdzam…"):(panel.en?"Verify and repair":"Sprawdź i napraw")
                enabled:!launcher.busy&&!launcher.inGame
                onClicked:launcher.call("verify")
            }
        }
    }
    Section {
        Reveal {target:memory;delay:47;distance:10}
        id:memory;y:summary.height+12;width:parent.width;height:parent.height-y
        Heading {x:18;y:15;symbol:"memory";title:panel.en?"RAM limit":"Limit pamięci RAM"}
        Label {
            anchors.right:parent.right;anchors.rightMargin:19;y:15;font.pixelSize:12;color:"#adadad"
            text:panel.en?"Applies on next launch":"Od następnego uruchomienia gry"
        }
        MemoryPicker {
            x:16;width:parent.width-32;anchors.bottom:parent.bottom;anchors.bottomMargin:16
            enabled:!launcher.busy;current:launcher.memory
            onSelected:gb=>launcher.call("settings",[launcher.game,gb])
        }
    }
}
