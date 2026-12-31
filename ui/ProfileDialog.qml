// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

QQ.Popup {
    id:dialog
    required property var launcher
    readonly property bool en:launcher.english
    property var editing:null
    property string problem:""
    property string version:""
    readonly property var release:launcher.versions.find(it=>it.key==="kumare:"+version)
    property string loader:""
    readonly property bool vanilla:loader==="vanilla"
    function chooseVersion(v) {
        version=v
        if(!loader || (loader==="kumare" && release?.vanilla) || (loader==="forge" && !release?.forge))
            loader=release?.vanilla?"vanilla":"kumare"
    }
    property int memory:4
    property string preset:"fast"
    property bool removing:false
    property alias field:nameInput
    property alias submit:saveButton
    function edit(item,preferred) {
        editing=item||null
        removing=false
        memory=0
        preset="fast"
        problem=""
        loader=editing?.loader || preferred || ""
        chooseVersion(editing?editing.key.split(":")[1]:launcher.version)
        nameInput.text=editing?editing.title:""
        open()
        nameInput.forceActiveFocus()
        nameInput.selectAll()
    }
    function save() {
        if (launcher.busy) return
        problem=""
        const name=nameInput.text.trim()
        if (removing) launcher.call("profile-remove",[editing.key])
        else if (editing) launcher.call("profile-rename",[editing.key,name])
        else launcher.call("profile-create",[name,version,preset,memory,"marsh",loader==="kumare"?"compat":loader])
    }
    anchors.centerIn:parent
    width:500;height:body.implicitHeight+2*padding;padding:18
    modal:true;focus:true
    closePolicy:launcher.busy?QQ.Popup.NoAutoClose:QQ.Popup.CloseOnEscape|QQ.Popup.CloseOnPressOutside
    background:LiquidGlass {radius:22;denseGlass:true}
    QQ.Overlay.modal:Frost {modal:true;corner:Window.window?.corner || 0}
    exit:Transition {
        NumberAnimation {property:"scale";to:.966;duration:140;easing.type:Easing.InCubic}
        NumberAnimation {property:"opacity";to:0;duration:135}
    }
    enter:Transition {
        NumberAnimation {property:"scale";from:0.93;to:1;duration:190;easing.type:Easing.OutCubic}
        NumberAnimation {property:"opacity";from:0;to:1;duration:160}
    }
    contentItem:Column {
        id:body;spacing:dialog.editing?13:6
        KumareText {
            text:dialog.removing?(dialog.en?"Remove profile?":"Usunąć profil?"):
                 dialog.editing?(dialog.en?"Edit profile":"Edytuj profil"):(dialog.en?"New profile":"Nowy profil")
            font.pixelSize:24;font.weight:Font.Bold
        }
        QQ.TextField {
    renderType: TextInput.NativeRendering; font.hintingPreference:Font.PreferVerticalHinting
            id:nameInput; property QtObject motionnameInput: KumareMotion { target:nameInput; dx:-9; dy:0; zoom:0; lag:0;  }
            width:parent.width;height:48;leftPadding:15;rightPadding:15
            visible:!dialog.removing
            enabled:!launcher.busy;maximumLength:32;selectByMouse:true
            color:"white";placeholderText:dialog.en?"Profile name":"Nazwa profilu";placeholderTextColor:"#adadad"
            font.family:"Poppins";font.pixelSize:15
            background:LiquidGlass {focused:nameInput.activeFocus}
            onAccepted:if(saveButton.enabled)dialog.save()
            onTextChanged:dialog.problem=""
        }
        KumareText {visible:!dialog.editing;text:dialog.en?"Minecraft version":"Wersja Minecraft";font.pixelSize:13;color:"#c9c9c9"}
        QQ.ComboBox {
            id:versions; property QtObject motionversions: KumareMotion { target:versions; dx:0; dy:7; zoom:0; lag:25;  }
            objectName:"profileVersions"
            width:body.width;height:40;visible:!dialog.editing;enabled:!launcher.busy
            model:launcher.versions
            currentIndex:launcher.versions.findIndex(it=>it.key==="kumare:"+dialog.version)
            onActivated:i=>dialog.chooseVersion(model[i].key.split(":")[1])
            Accessible.name:dialog.en?"Minecraft version":"Wersja Minecraft"
            function caption(item){
                return item.key.split(":")[1]+(item.major?"   ·   Java "+item.major:"")
            }
            background:LiquidGlass {focused:versions.visualFocus;hot:versions.hovered}
            contentItem:KumareText {
                leftPadding:14;font.pixelSize:14
                text:versions.currentIndex<0?"":versions.caption(versions.model[versions.currentIndex])
            }
            indicator:Glyph {x:versions.width-34;anchors.verticalCenter:parent.verticalCenter;text:"expand_more"}
            delegate:QQ.ItemDelegate {
                required property var modelData
                required property int index
                width:versions.width-12;height:36
                highlighted:versions.highlightedIndex===index
                background:LiquidGlass {emphasized:parent.highlighted;subtle:!parent.highlighted;hot:parent.hovered}
                contentItem:KumareText {text:versions.caption(parent.modelData);font.pixelSize:13}
            }
            popup:QQ.Popup {
                y:versions.height+4;width:versions.width;padding:6
                height:Math.min(258,versions.count*36+12)
                background:LiquidGlass {denseGlass:true;radius:12}
                contentItem:ListView {
                    clip:true;model:versions.delegateModel;currentIndex:versions.highlightedIndex
                    QQ.ScrollBar.vertical:QQ.ScrollBar {width:6}
                }
            }
        }
        Row {
            id:loaders; property QtObject motionloaders: KumareMotion { target:loaders; dx:0; dy:9; zoom:0; lag:50;  };visible:!dialog.editing;spacing:6;width:body.width
            Repeater {
                model:["vanilla","fabric","forge","kumare"]
                KumareButton {
                    required property string modelData
                    objectName:"loader-"+modelData
                    visible:modelData!=="kumare" || !dialog.release?.vanilla
                    width:(loaders.width-(dialog.release?.vanilla?12:18))/(dialog.release?.vanilla?3:4)
                    height:36;size:13
                    text:modelData==="kumare"?"kumare":modelData.charAt(0).toUpperCase()+modelData.slice(1)
                    brand:dialog.loader===modelData
                    enabled:!launcher.busy && (modelData!=="forge" || !!dialog.release?.forge)
                    onClicked:dialog.loader=modelData
                }
            }
        }
        KumareText {visible:!dialog.editing;text:dialog.en?"RAM limit":"Limit pamięci RAM";font.pixelSize:13;color:"#c9c9c9"}
        MemoryPicker {
            visible:!dialog.editing;width:body.width;enabled:!launcher.busy
            maxGB:launcher.presetMax;current:dialog.memory;onSelected:gb=>dialog.memory=gb
        }
        KumareText {visible:!dialog.editing;text:dialog.en?"Graphics preset":"Tryb grafiki";font.pixelSize:13;color:"#c9c9c9"}
        Row {
            visible:!dialog.editing;spacing:8
            Repeater {
                model:["fast","balanced"]
                KumareButton {
                    required property string modelData
                    width:(body.width-8)/2;size:14
                    text:modelData==="fast"?(dialog.en?"Max FPS":"Maks. FPS"):(dialog.en?"Balanced":"Balans")
                    iconName:modelData==="fast"?"speed":"balance"
                    brand:dialog.preset===modelData;enabled:!launcher.busy
                    onClicked:dialog.preset=modelData
                }
            }
        }
        KumareText {
            width:parent.width;wrapMode:Text.WordWrap;color:"#bfbfbf";font.pixelSize:13
            text:dialog.problem || (launcher.busy?(dialog.en?"Saving…":"Zapisywanie…"):
                dialog.removing?(dialog.en?"The profile will leave the list. Its worlds and files will remain on disk.":"Profil zniknie z listy. Światy i pliki pozostaną na dysku."):
                dialog.editing?"Minecraft "+dialog.version+"  ·  "+dialog.loader:
                dialog.loader==="forge"?"Forge "+(dialog.release?.forge||"")+(dialog.en?" · Add Forge JARs in Mods.":" · Dodawaj pliki JAR Forge w zakładce Mody."):
                dialog.loader==="fabric"?(dialog.en?"Clean Fabric. Add mods in the store.":"Czysty Fabric. Mody dodasz w sklepie.")+
                    (dialog.release?.forge?"":(dialog.en?" Forge is unavailable for this version.":" Brak Forge dla tej wersji.")):
                dialog.vanilla && !dialog.release?.forge?(dialog.en?"Forge is unavailable for this version. Choose Fabric to use mods.":"Brak Forge dla tej wersji. Aby dodać mody, wybierz Fabric."):

                dialog.vanilla?(dialog.en?"Vanilla Minecraft with separate worlds and settings. No mods.":"Czysty Minecraft z osobnymi światami i ustawieniami, bez modów."):
                (dialog.en?"Kumare menu only. Add optional mods in the store.":"Tylko menu Kumare. Dodatkowe mody wybierzesz w sklepie."))
        }
        Item {
            width:parent.width;height:42
            KumareButton {
                visible:!!dialog.editing&&!dialog.removing
                iconName:"delete";plain:true;enabled:!launcher.busy
                tip:dialog.en?"Remove from list":"Usuń z listy"
                onClicked:{dialog.problem="";dialog.removing=true}
            }
            Row {
                anchors.right:parent.right;spacing:8
                KumareButton {text:dialog.en?"Cancel":"Anuluj";plain:true;enabled:!launcher.busy;onClicked:dialog.close()}
                KumareButton {
                    id:saveButton; property QtObject motionsaveButton: KumareMotion { target:saveButton; dx:0; dy:10; zoom:.035; lag:75;  };brand:true
                    enabled:!launcher.busy&&(dialog.removing||!!nameInput.text.trim())
                    text:dialog.removing?(dialog.en?"Remove":"Usuń"):dialog.editing?(dialog.en?"Save":"Zapisz"):(dialog.en?"Create":"Utwórz")
                    onClicked:dialog.save()
                }
            }
        }
    }
}
