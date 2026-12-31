// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Dialogs
import QtQuick.Controls as QQ

Item {
    id: panel
    required property var launcher
    readonly property var profiles: launcher.items.filter(it=>it.kumare && (it.custom || it.key==="kumare:"+launcher.version))
    readonly property string loaderName:picked.loader==="forge"?"Forge":"Fabric"
    readonly property var picked: launcher.byKey(launcher.modKey)
    readonly property int current: profiles.findIndex(it=>it.key===launcher.modKey)
    property bool reverse:false
    readonly property int activeCount: launcher.mods.filter(m=>m.enabled!==false).length
    FileDialog {
        id:modPicker
        title:launcher.english?"Choose a trusted "+panel.loaderName+" mod":"Wybierz zaufany mod "+panel.loaderName
        nameFilters:[(launcher.english?panel.loaderName+" mods":"Mody "+panel.loaderName)+" (*.jar *.JAR)"]
        fileMode:FileDialog.OpenFiles
        onAccepted:launcher.importJars(launcher.modKey,Array.from(selectedFiles,url=>url.toString()))
    }
    function resetSearch() {search.clear()}
    function step(offset) {
        const it=profiles[(current+offset+profiles.length)%profiles.length]
        if(it) { search.clear();launcher.openMods(it.key) }
    }
    KumareText {text:(launcher.english?"Mods":"Mody");font.pixelSize:34;font.weight:Font.Bold;font.letterSpacing:-1}
    KumareText {
        y:43;color:"#acacac";font.pixelSize:12
        text:launcher.english?"Drop JAR files anywhere in the window":"Przeciągnij pliki JAR na okno launchera"
    }
    Row {
        anchors.right:parent.right;spacing:9
        KumareButton {
            text:launcher.english?"Store":"Sklep";iconName:"storefront";enabled:!launcher.busy
            onClicked:launcher.navigate(5)
        }
        KumareButton {
            text:(launcher.english?"Add JAR":"Dodaj JAR");iconName:"add";brand:true;enabled:!launcher.busy;visible:!!panel.picked.kumare
            tip:(launcher.english?"Use trusted files only. Mods run code with access to your computer.":"Wybieraj tylko zaufane pliki. Mody uruchamiają kod z dostępem do komputera.")
            onClicked:modPicker.open()
        }
        KumareButton {text:(launcher.english?"Mods folder":"Folder modów");iconName:"folder_open";enabled:!!launcher.modFolder;onClicked:Qt.openUrlExternally(launcher.modFolder+"/mods")}
        KumareButton {iconName:"refresh";tip:(launcher.english?"Refresh list":"Odśwież listę");enabled:!launcher.busy;onClicked:launcher.openMods(launcher.modKey)}
    }
    LiquidGlass {
        id:bar; property QtObject motionbar: KumareMotion { target:bar; dx:0; dy:-8; zoom:0; lag:0;  };y:72;width:parent.width;height:76;radius:16;subtle:true
        Row {
            x:10;anchors.verticalCenter:parent.verticalCenter;spacing:7
            KumareButton {plain:true;iconName:"chevron_left";tip:(launcher.english?"Previous profile":"Poprzedni profil");enabled:!launcher.busy&&panel.profiles.length>1;onClicked:panel.step(-1)}
            Item {
                width:Math.min(300,bar.width*0.32);height:42
                KumareText {text:panel.loaderName+"  ·  "+panel.picked.title+"  "+(launcher.modKey.split(":")[1]||"");width:parent.width;font.weight:Font.DemiBold;font.pixelSize:16}
                KumareText {y:24;text:launcher.task==="mods"?(launcher.english?"Loading…":"Wczytuję…"):panel.activeCount+(launcher.english?" active   ·   ":" aktywnych   ·   ")+launcher.mods.length+(launcher.english?" in profile":" w profilu");font.pixelSize:12;color:"#b8b8b8"}
            }
            KumareButton {plain:true;iconName:"chevron_right";tip:(launcher.english?"Next profile":"Następny profil");enabled:!launcher.busy&&panel.profiles.length>1;onClicked:panel.step(1)}
        }
        KumareButton {
            id:order; property QtObject motionorder: KumareMotion { target:order; dx:9; dy:0; zoom:0; lag:45;  };anchors.right:parent.right;anchors.rightMargin:15;anchors.verticalCenter:parent.verticalCenter
            text:panel.reverse?"Z–A":"A–Z";size:13;iconName:"sort_by_alpha";onClicked:panel.reverse=!panel.reverse
        }
        SearchBox {
            id:search; property QtObject motionsearch: KumareMotion { target:search; dx:-10; dy:0; zoom:0; lag:55;  };english:launcher.english;width:parent.width*0.33;anchors.right:order.left;anchors.rightMargin:10;anchors.verticalCenter:parent.verticalCenter
            placeholderText:(launcher.english?"Search mods":"Szukaj modów")
        }
    }
    GridView {
        id:grid; property QtObject motiongrid: KumareMotion { target:grid; dx:0; dy:11; zoom:0; lag:75;  }
        y:158;width:parent.width;height:parent.height-y;clip:true
        cellWidth:Math.floor((width-4)/(width>=1150?3:2));cellHeight:92
        boundsBehavior:Flickable.StopAtBounds
        readonly property string query:search.text.trim().toLowerCase()
        model:{
            const filtered=launcher.mods.filter(m=>[m.name,m.version,m.file].join(" ").toLowerCase().includes(query))
            return panel.reverse?filtered.reverse():filtered
        }
        onModelChanged:positionViewAtBeginning()
        QQ.ScrollBar.vertical:QQ.ScrollBar {}
        populate:Transition {
            NumberAnimation {property:"scale";from:.96;to:1;duration:270;easing.type:Easing.OutCubic}
        }
        displaced:Transition {NumberAnimation {properties:"x,y";duration:240;easing.type:Easing.OutCubic}}
        delegate:LiquidGlass {
            id:mod
            required property var modelData
            width:grid.cellWidth-12;height:80;radius:15
            hot:hover.hovered
            scale:hover.hovered?1.014:1
            Behavior on scale {NumberAnimation {duration:195;easing.type:Easing.OutCubic}}
            readonly property bool on: modelData.enabled!==false
            opacity:on?1:0.7
            Behavior on opacity {NumberAnimation{duration:160}}

            HoverHandler {id:hover}
            Hint {visible:hover.hovered;delay:550;text:mod.modelData.description||mod.modelData.file}
            Rectangle {
                x:14;y:14;width:52;height:52;radius:12;color:Qt.alpha(launcher.accent,.1)
                Image {
                    id:logo; property QtObject motionlogo: KumareMotion { target:logo; dx:0; dy:4; zoom:.09; lag:0; hot:hover.hovered; grow:.09; tilt:3 };anchors.centerIn:parent;width:46;height:46
                    readonly property string key:mod.modelData.id||""
                    source:mod.modelData.icon||(["scalablelux", "languagereload", "opsec", "fabric-api", "lithium", "entityculling", "vmp", "placeholder-api", "sodium-extra", "yet_another_config_lib_v3", "debugify", "cloth-config", "viafabric", "appleskin", "modmenu", "viaversion", "modernfix", "voicechat", "ferritecore", "immediatelyfast", "sodium", "cull-fewer-leaves"].includes(key)?"art/store/"+key+".png":"")
                    sourceSize:Qt.size(128,128);fillMode:Image.PreserveAspectFit;mipmap:true
                }
                Glyph {visible:logo.status!==Image.Ready;anchors.centerIn:parent;text:"extension";color:"#b4b4b4"}
            }
            KumareText {x:80;y:16;width:parent.width-x-(panel.picked.kumare?80:18);text:mod.modelData.name==="ViaFabric"?"ViaFabric + ViaVersion":mod.modelData.name;font.pixelSize:16;font.weight:Font.DemiBold}
            KumareText {x:80;y:43;width:parent.width-x-(panel.picked.kumare?80:18);text:mod.modelData.version||mod.modelData.file;color:"#b8b8b8";font.pixelSize:13}
            QQ.AbstractButton {
                id:toggle
                anchors.right:parent.right;anchors.rightMargin:12;anchors.verticalCenter:parent.verticalCenter
                visible:!!panel.picked.kumare
                width:48;height:42;hoverEnabled:true
                Accessible.name:(mod.on?(launcher.english?"Disable ":"Wyłącz "):(launcher.english?"Enable ":"Włącz "))+mod.modelData.name
                enabled:!launcher.busy&&!mod.modelData.locked
                onClicked:launcher.call("mod-toggle",[launcher.modKey,mod.modelData.file])
                HoverHandler {cursorShape:Qt.PointingHandCursor}
                background:null
                contentItem:Item {
                    Glyph {visible:!!mod.modelData.locked;anchors.centerIn:parent;text:"lock";font.pixelSize:17;color:"#999999"}
                    Rectangle {
                        visible:!mod.modelData.locked;anchors.centerIn:parent;width:40;height:23;radius:12
                        color:mod.on?launcher.accent:"#626262";scale:toggle.visualFocus?1.1:1
                        Behavior on color {ColorAnimation{duration:180}}
                        Rectangle {
                            width:17;height:17;radius:9;y:3;x:mod.on?20:3;color:mod.on?"#1e1e1e":"#fff"
                            Behavior on x {NumberAnimation{duration:180;easing.type:Easing.OutCubic}}
                        }
                    }
                }
            }
        }
        KumareText {anchors.centerIn:parent;visible:!grid.count;color:"#c3c3c3";text:launcher.task==="mods"?(launcher.english?"Loading mods…":"Wczytuję mody…"):grid.query?(launcher.english?"No matching mods":"Brak pasujących modów"):(launcher.english?"No mods in this profile yet":"Ten profil nie ma jeszcze modów")}
    }
}
