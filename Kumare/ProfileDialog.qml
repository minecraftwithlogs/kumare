import QtQuick
import QtQuick.Controls as QQ

QQ.Popup {
    id:dialog
    required property var launcher
    readonly property bool en:launcher.english
    property var editing:null
    property string problem:""
    property string version:""
    property int memory:4
    property string preset:"fast"
    property bool compatibility:false
    property bool removing:false
    property alias field:nameInput
    property alias submit:saveButton
    function edit(item) {
        editing=item||null
        removing=false
        memory=launcher.memory
        preset="fast"
        compatibility=false
        problem=""
        version=editing?editing.key.split(":")[1]:launcher.version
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
        else launcher.call("profile-create",[name,version,preset,memory,"marsh",compatibility?"compat":"full"])
    }
    anchors.centerIn:parent
    width:500;height:body.implicitHeight+2*padding;padding:24
    modal:true;focus:true
    closePolicy:launcher.busy?QQ.Popup.NoAutoClose:QQ.Popup.CloseOnEscape|QQ.Popup.CloseOnPressOutside
    background:LiquidGlass {radius:22;denseGlass:true}
    QQ.Overlay.modal:Rectangle {color:"#99000000"}
    exit:Transition {
        NumberAnimation {property:"scale";to:.966;duration:140;easing.type:Easing.InCubic}
        NumberAnimation {property:"opacity";to:0;duration:135}
    }
    enter:Transition {
        NumberAnimation {property:"scale";from:0.93;to:1;duration:190;easing.type:Easing.OutCubic}
        NumberAnimation {property:"opacity";from:0;to:1;duration:160}
    }
    contentItem:Column {
        id:body;spacing:dialog.editing?13:9
        Label {
            text:dialog.removing?(dialog.en?"Remove profile?":"Usunąć profil?"):
                 dialog.editing?(dialog.en?"Edit profile":"Edytuj profil"):(dialog.en?"New profile":"Nowy profil")
            font.pixelSize:24;font.weight:Font.Bold
        }
        QQ.TextField {
            id:nameInput
            width:parent.width;height:48;leftPadding:15;rightPadding:15
            visible:!dialog.removing
            enabled:!launcher.busy;maximumLength:32;selectByMouse:true
            color:"white";placeholderText:dialog.en?"Profile name":"Nazwa profilu";placeholderTextColor:"#adadad"
            font.family:"Poppins";font.pixelSize:15
            background:LiquidGlass {focused:nameInput.activeFocus}
            onAccepted:if(saveButton.enabled)dialog.save()
            onTextChanged:dialog.problem=""
        }
        Label {visible:!dialog.editing;text:dialog.en?"Minecraft version":"Wersja Minecraft";font.pixelSize:13;color:"#c9c9c9"}
        Row {
            visible:!dialog.editing;spacing:8
            Repeater {
                model:launcher.versions
                Action {
                    required property var modelData
                    text:modelData.key.split(":")[1];width:(body.width-16)/3;size:14
                    brand:text===dialog.version;enabled:!launcher.busy
                    onClicked:dialog.version=text
                }
            }
        }
        Label {visible:!dialog.editing;text:dialog.en?"RAM limit":"Limit pamięci RAM";font.pixelSize:13;color:"#c9c9c9"}
        MemoryPicker {
            visible:!dialog.editing;width:body.width;enabled:!launcher.busy
            current:dialog.memory;onSelected:gb=>dialog.memory=gb
        }
        Label {visible:!dialog.editing;text:dialog.en?"Graphics preset":"Tryb grafiki";font.pixelSize:13;color:"#c9c9c9"}
        Row {
            visible:!dialog.editing;spacing:8
            Repeater {
                model:["fast","balanced"]
                Action {
                    required property string modelData
                    width:(body.width-8)/2;size:14
                    text:modelData==="fast"?(dialog.en?"Max FPS":"Maks. FPS"):(dialog.en?"Balanced":"Balans")
                    iconName:modelData==="fast"?"speed":"balance"
                    brand:dialog.preset===modelData;enabled:!launcher.busy
                    onClicked:dialog.preset=modelData
                }
            }
        }
        Label {visible:!dialog.editing;text:dialog.en?"Mod pack":"Zestaw modów";font.pixelSize:13;color:"#c9c9c9"}
        Row {
            visible:!dialog.editing;spacing:8
            Action {
                objectName:"fullPack"
                width:(body.width-8)/2;size:14
                text:dialog.en?"Full pack":"Pełny zestaw";iconName:"extension"
                brand:!dialog.compatibility;enabled:!launcher.busy
                onClicked:dialog.compatibility=false
            }
            Action {
                objectName:"compatibilityMode"
                width:(body.width-8)/2;size:14
                text:dialog.en?"Compatibility":"Zgodność";iconName:"build"
                brand:dialog.compatibility;enabled:!launcher.busy
                onClicked:dialog.compatibility=true
            }
        }
        Label {
            width:parent.width;wrapMode:Text.WordWrap;color:"#bfbfbf";font.pixelSize:13
            text:dialog.problem || (launcher.busy?(dialog.en?"Saving…":"Zapisywanie…"):
                dialog.removing?(dialog.en?"The profile will leave the list. Its worlds and files will remain on disk.":"Profil zniknie z listy. Światy i pliki pozostaną na dysku."):
                dialog.editing?"Minecraft "+dialog.version:
                dialog.compatibility?(dialog.en?"Only kumare and Fabric API will be active.":"Aktywne będą tylko kumare i Fabric API."):
                (dialog.en?"All bundled mods will be active.":"Wszystkie mody z paczki będą aktywne."))
        }
        Item {
            width:parent.width;height:42
            Action {
                visible:!!dialog.editing&&!dialog.removing
                iconName:"delete";plain:true;enabled:!launcher.busy
                tip:dialog.en?"Remove from list":"Usuń z listy"
                onClicked:{dialog.problem="";dialog.removing=true}
            }
            Row {
                anchors.right:parent.right;spacing:8
                Action {text:dialog.en?"Cancel":"Anuluj";plain:true;enabled:!launcher.busy;onClicked:dialog.close()}
                Action {
                    id:saveButton;brand:true
                    enabled:!launcher.busy&&(dialog.removing||!!nameInput.text.trim())
                    text:dialog.removing?(dialog.en?"Remove":"Usuń"):dialog.editing?(dialog.en?"Save":"Zapisz"):(dialog.en?"Create":"Utwórz")
                    onClicked:dialog.save()
                }
            }
        }
    }
}
