// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ
import QtQuick.Dialogs

Item {
    id:shop
    required property var launcher
    readonly property bool en:launcher.english
    property int tab:0
    property var hits:[]
    property var selected:null
    property string status:""
    readonly property string provider:"modrinth"
    property string targetKey:""
    readonly property var targets:launcher.items.filter(it=>it.kumare&&!it.vanilla)
    readonly property var versions:[...new Set(targets.map(it=>it.key.split(":")[1]))]
    readonly property string version:targetKey.split(":")[1]||launcher.version
    readonly property var profiles:targets.filter(it=>it.key.split(":")[1]===version)
    readonly property var target:launcher.byKey(targetKey)
    readonly property bool fabric:["fabric","kumare"].includes(target.loader)
    readonly property bool locked:launcher.inGame&&targetKey===launcher.game
    property var editions:[]
    property string editionStatus:""
    function chooseTarget(key){
        if(!key||launcher.busy||key===targetKey)return
        targetKey=key;hits=[];status="";editions=[]
        launcher.call("store",[key])
    }
    function receiveVersions(obj){
        if(obj.game!==targetKey||obj.project!==selected?.id)return
        editions=obj.storeVersions
        edition.currentIndex=editions.length?0:-1
        editionStatus=editions.length?"":(en?"No compatible stable release.":"Brak zgodnego stabilnego wydania.")
    }
    component Selector: QQ.ComboBox {
        id:combo
        height:40;font.pixelSize:14;enabled:!shop.launcher.busy && count>0
        background:LiquidGlass {focused:combo.visualFocus;hot:combo.hovered}
        contentItem:KumareText {leftPadding:13;rightPadding:34;text:combo.displayText;font.pixelSize:14}
        indicator:Glyph {x:combo.width-31;anchors.verticalCenter:parent.verticalCenter;text:"expand_more"}
        delegate:QQ.ItemDelegate {
            required property int index
            required property string modelData
            width:combo.width;height:38
            contentItem:KumareText {text:modelData;font.pixelSize:14}
            background:Rectangle {color:combo.highlightedIndex===index?"#3b3e49":"#1c1e25"}
        }
    }
    readonly property string term:search.text.trim()
    readonly property var names:({
        "opsec":["OpSec","shield","Prywatność i ochrona","Privacy protection","#b9a2ff"],
        "sodium":["Sodium","speed","Płynniejsze renderowanie","Smoother rendering","#78ddba"],
        "voicechat":["Simple Voice Chat","mic","Rozmowy głosowe","Proximity chat","#8fbeff"],
        "viafabric":["ViaFabric","hub","Inne wersje serwerów","Server compatibility","#ffae82"],
        "lithium":["Lithium","bolt","Optymalizacja gry","Game performance","#ffd77b"],
        "modmenu":["Mod Menu","widgets","Przegląd modów w grze","In-game mod browser","#a6c5ff"],
        "appleskin":["AppleSkin","nutrition","Głód i nasycenie","Food and saturation","#f99798"],
        "sodium-extra":["Sodium Extra","tune","Opcje grafiki","Graphics settings","#78ddba"],
        "immediatelyfast":["ImmediatelyFast","rocket_launch","Szybszy interfejs","Faster UI","#e9abff"],
        "entityculling":["EntityCulling","visibility_off","Pomijanie ukrytych obiektów","Skip hidden entities","#8fbeff"],
        "modernfix":["ModernFix","build","Pamięć i ładowanie","Memory and loading","#ffc390"],
        "ferritecore":["FerriteCore","memory","Mniejsze zużycie RAM","Lower memory use","#a6c5ff"],
        "scalablelux":["ScalableLux","light_mode","Oświetlenie","Lighting","#ffd77b"],
        "vmp":["Very Many Players","groups","Wydajność multiplayer","Multiplayer performance","#78ddba"],
        "cull-fewer-leaves":["Cull Fewer Leaves","eco","Renderowanie liści","Leaf rendering","#9add9c"],
        "debugify":["Debugify","bug_report","Poprawki błędów","Bug fixes","#ffc390"],
        "languagereload":["Language Reload","translate","Szybka zmiana języka","Fast language switching","#b9a2ff"],
        "cloth-config":["Cloth Config","settings","Biblioteka konfiguracji","Configuration library","#a6c5ff"],
        "placeholder-api":["Placeholder API","code","Biblioteka tekstu","Text library","#a6c5ff"],
        "yet_another_config_lib_v3":["YACL","code","Biblioteka konfiguracji","Configuration library","#a6c5ff"],
        "fabric-api":["Fabric API","layers","Biblioteka dla modów","Mod library","#c1c3d0"]
    })
    function title(id){return names[id]?.[0]||id}
    function installed(id){return launcher.modKey===targetKey && launcher.mods.find(m=>m.id===id)}
    function reset(){
        targetKey=(targets.find(it=>it.key===launcher.game)||targets.find(it=>it.key==="kumare:"+launcher.version)||targets[0])?.key||""
        hits=[];status="";search.clear();tab=0;grid.positionViewAtBeginning()
    }
    function browse(){
        Qt.openUrlExternally("https://modrinth.com/mods?q="+encodeURIComponent(term)+"&v="+version+"&g="+(fabric?"fabric":"forge"))
    }
    function runSearch(){
        if(tab===0||launcher.busy||!targetKey)return
        status="";hits=[]
        launcher.call("store-search",[targetKey,provider,term])
    }
    function results(obj){
        if(obj.provider!==provider || obj.game!==targetKey || tab===0)return
        hits=obj.storeResults
        status=hits.length?"":(en?"No compatible mods found.":"Brak zgodnych wyników.")
    }
    readonly property var cards:{
        if(tab!==0)return hits
        if(launcher.modKey!==targetKey)return []
        let rows=[]
        const keys=Object.keys(names)
        for(const id of keys){
            const item=launcher.storeCatalog.find(it=>it.id===id)
            if(!item && id!=="opsec")continue
            const n=names[id]
            if(![id,n[0],n[2],n[3]].join(" ").toLowerCase().includes(term.toLowerCase()))continue
            rows.push({id:id,name:n[0],symbol:n[1],about:item?n[en?3:2]:(en?"Unavailable on ":"Brak wydania na ")+shop.version,color:n[4],spec:item})
        }
        return rows
    }
    FileDialog {
        id:files
        nameFilters:["Minecraft (*.jar *.JAR)"];fileMode:FileDialog.OpenFiles
        onAccepted:launcher.importJars(shop.targetKey,Array.from(selectedFiles,x=>x.toString()))
    }
    KumareText {text:shop.en?"Mod store":"Sklep z modami";font.pixelSize:33;font.weight:Font.Bold;font.letterSpacing:-1}
    Row {
        y:55;spacing:10
        KumareText {text:"Minecraft";height:40;font.pixelSize:14;color:"#ced0db"}
        Selector {
            objectName:"storeMinecraft";width:140;model:shop.versions
            currentIndex:shop.versions.indexOf(shop.version)
            Accessible.name:"Minecraft"
            onActivated:i=>shop.chooseTarget(shop.targets.find(it=>it.key.split(":")[1]===shop.versions[i]).key)
        }
        KumareText {text:shop.en?"Profile":"Profil";height:40;font.pixelSize:14;color:"#ced0db"}
        Selector {
            id:profile; property QtObject motionprofile: KumareMotion { target:profile; dx:-10; dy:0; zoom:0; lag:25;  };objectName:"storeProfile";width:Math.min(345,shop.width-320)
            model:shop.profiles.map(it=> (it.custom?it.title:"Kumare")+"  ·  "+(it.loader==="forge"?"Forge":"Fabric"))
            currentIndex:shop.profiles.findIndex(it=>it.key===shop.targetKey)
            Accessible.name:shop.en?"Profile":"Profil"
            onActivated:i=>shop.chooseTarget(shop.profiles[i].key)
        }
    }
    Row {
        anchors.right:parent.right;y:7;spacing:7
        KumareButton {text:shop.en?"Import JAR":"Importuj JAR";size:12;iconName:"upload_file";enabled:!launcher.busy&&!(!shop.targetKey);onClicked:files.open()}
        KumareButton {text:shop.en?"My mods":"Moje mody";size:12;iconName:"extension";enabled:!launcher.busy;onClicked:launcher.openMods(shop.targetKey)}
    }
    Row {
        id:tabs; property QtObject motiontabs: KumareMotion { target:tabs; dx:-13; dy:0; zoom:0; lag:55;  };y:111;spacing:5
        Repeater {
            model:["Featured","Modrinth"]
            KumareButton {
                required property int index
                required property string modelData
                objectName:"storeTab"+index
                iconSource:index===1?"art/store/modrinth.png":""
                iconName:index===0?"star":""
                text:modelData;size:15;iconSize:24;brand:shop.tab===index;enabled:!launcher.busy
                onClicked:{shop.tab=index;shop.hits=[];shop.status="";search.clear();grid.positionViewAtBeginning()}
            }
        }
    }
    SearchBox {
        id:search; property QtObject motionsearch: KumareMotion { target:search; dx:12; dy:0; zoom:0; lag:65;  };objectName:"storeSearch";english:shop.en;y:110
        anchors.left:tabs.right;anchors.leftMargin:16;anchors.right:parent.right;anchors.rightMargin:shop.tab?50:0
        placeholderText:shop.en?"Search mods":"Szukaj modów"
        maximumLength:64
        onAccepted:shop.runSearch()
        onTextChanged:if(shop.tab){shop.hits=[];shop.status=""}
    }
    KumareButton {y:111;anchors.right:parent.right;visible:shop.tab!==0;iconName:"search";enabled:!launcher.busy;onClicked:shop.runSearch()}
    KumareText {
        y:167;font.pixelSize:20;font.weight:Font.DemiBold
        text:shop.tab===0?"Best for Kumare":"Modrinth"
    }
    KumareButton {
        anchors.right:parent.right;y:160;plain:true;size:12;iconName:"open_in_new"
        visible:shop.tab!==0;text:shop.en?"Open website":"Otwórz stronę";onClicked:shop.browse()
    }
    GridView {
        id:grid; property QtObject motiongrid: KumareMotion { target:grid; dx:0; dy:12; zoom:0; lag:90;  };objectName:"storeGrid";y:206;width:parent.width;height:parent.height-y;clip:true
        visible:!(!shop.targetKey) && (shop.tab!==0||shop.fabric)
        cellWidth:Math.floor((width-6)/(width>1320?3:2));cellHeight:116
        model:shop.cards;boundsBehavior:Flickable.StopAtBounds
        QQ.ScrollBar.vertical:QQ.ScrollBar {}
        onModelChanged:positionViewAtBeginning()
        delegate:LiquidGlass {
            id:tile
            required property var modelData
            width:grid.cellWidth-9;height:105;radius:15;hot:pointer.hovered
            readonly property var found:shop.installed(modelData.id)
            readonly property color tint:modelData.color||(shop.tab===1?"#76dab1":"#ffa17b")
            HoverHandler {id:pointer}
            Rectangle {
                x:13;anchors.verticalCenter:parent.verticalCenter;width:66;height:66;radius:14;color:Qt.alpha(tile.tint,.09)
                Image {
                    id:art; property QtObject motionart: KumareMotion { target:art; dx:0; dy:5; zoom:.08; lag:0; hot:pointer.hovered; grow:.085; tilt:-3 };anchors.centerIn:parent;width:62;height:62;fillMode:Image.PreserveAspectFit;mipmap:true
                    sourceSize:Qt.size(128,128)
                    source:tile.modelData.url?(tile.modelData.icon||""):"art/store/"+tile.modelData.id+".png"
                }
                Glyph {visible:art.status!==Image.Ready;anchors.centerIn:parent;text:tile.modelData.symbol||"extension";color:tile.tint;font.pixelSize:25}
            }
            Column {
                x:91;width:button.x-x-6;anchors.verticalCenter:parent.verticalCenter;spacing:3
                KumareText {width:parent.width;text:tile.modelData.name;font.pixelSize:16;font.weight:Font.DemiBold}
                KumareText {width:parent.width;text:tile.modelData.about||"";wrapMode:Text.WordWrap;maximumLineCount:2;font.pixelSize:13;color:"#b4b6c1"}
            }
            KumareButton {
                id:button;objectName:"storeItem-"+tile.modelData.id
                anchors.right:parent.right;anchors.rightMargin:11;anchors.verticalCenter:parent.verticalCenter
                size:13;height:40;iconSize:19
                text:shop.tab?(shop.en?"Details":"Szczegóły"):tile.found?(tile.found.enabled?(shop.en?"Added":"Dodano"):(shop.en?"Enable":"Włącz")):!tile.modelData.spec?"":shop.en?"Get":"Pobierz"
                iconName:shop.tab?"info":tile.found?(tile.found.enabled?"check":"power_settings_new"):tile.modelData.spec?"download":"block"
                enabled:!launcher.busy && (shop.tab!==0 || (!!tile.modelData.spec&&!shop.locked&&!tile.found?.enabled))
                tip:tile.modelData.spec?.file||tile.modelData.about||""
                onClicked:{
                    if(shop.tab){
                        shop.selected=tile.modelData;shop.editions=[]
                        shop.editionStatus=shop.en?"Loading releases…":"Pobieram wydania…"
                        confirm.open();launcher.call("store-versions",[shop.targetKey,shop.selected.id])
                    }
                    else if(tile.found)launcher.call("mod-toggle",[shop.targetKey,tile.found.file])
                    else {shop.selected=tile.modelData;confirm.open()}
                }
            }
        }
    }
    Column {
        visible:!grid.visible||grid.count===0
        width:parent.width-40;anchors.horizontalCenter:parent.horizontalCenter;y:219;spacing:14
        Glyph {anchors.horizontalCenter:parent.horizontalCenter;text:shop.tab?"travel_explore":"extension";font.pixelSize:32;color:launcher.accent}
        KumareText {
            width:parent.width;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap;font.pixelSize:14
            text:!grid.visible?(shop.en?"Choose a Fabric or Kumare profile for Featured mods.":"Do polecanych modów wybierz profil Fabric lub Kumare."):
                launcher.task==="store-search"?(shop.en?"Searching…":"Wyszukiwanie…"):shop.status?shop.status:
                shop.tab?(shop.en?"Enter a name or browse mods for ":"Wpisz nazwę lub przeglądaj mody dla ")+shop.version:
                (shop.en?"No matching mods":"Brak pasujących modów")
        }
        KumareButton {
            anchors.horizontalCenter:parent.horizontalCenter;enabled:!launcher.busy
            text:!grid.visible?(shop.en?"New profile":"Nowy profil"):!shop.tab?(shop.en?"Clear":"Wyczyść"):(shop.en?"Search":"Szukaj")
            onClicked:if(!grid.visible)launcher.newModProfile(shop.version);else if(!shop.tab)search.clear();else shop.runSearch()
        }
    }
    QQ.Popup {
        id:confirm;objectName:"storeConfirm";modal:true;focus:true;anchors.centerIn:parent
        width:Math.min(shop.width-36,510);padding:22;height:info.implicitHeight+44
        background:Rectangle {radius:19;color:Qt.alpha(Qt.tint("#0b0b0e",Qt.alpha(Window.window?.accent || "white",0.064)),1)}
        contentItem:Column {
            id:info; property QtObject motioninfo: KumareMotion { target:info; dx:0; dy:12; zoom:.015; lag:0;  };spacing:13
            KumareText {width:parent.width;text:shop.selected?.name||"";font.pixelSize:22;font.weight:Font.Bold}
            KumareText {width:parent.width;text:"Minecraft "+shop.version+"   /   "+profile.currentText;color:"#bcd9ff"}
            KumareText {width:parent.width;wrapMode:Text.WrapAnywhere;font.pixelSize:13;color:"#d1d2db";maximumLineCount:4;text:(shop.selected?.spec?.source||shop.provider)+"\n"+(shop.selected?.spec?.file||shop.selected?.about||"")}
            KumareText {visible:!!shop.selected?.url;width:parent.width;text:shop.editionStatus||(shop.en?"Mod version":"Wersja moda")}
            Selector {
                id:edition; property QtObject motionedition: KumareMotion { target:edition; dx:-8; dy:0; zoom:0; lag:60;  };objectName:"storeEdition";width:parent.width
                visible:!!shop.selected?.url&&shop.editions.length>0
                model:shop.editions.map(it=>it.name+(it.date?"   ·   "+it.date:""))
                Accessible.name:shop.en?"Mod version":"Wersja moda"
            }
            KumareText {width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:12;color:"#b7bac5"
                readonly property var deps:(shop.selected?.spec?.deps||[]).filter(k=>!shop.installed(k)?.enabled)
                text:(deps.length?(shop.en?"Also required — ":"Wymagane dodatki — ")+deps.map(k=>shop.title(k)).join(", ")+"\n":"")+(shop.en?"Install only trusted mods. They run code on your computer.":"Instaluj tylko zaufane mody. Uruchamiają kod na Twoim komputerze.")}
            Row {
                spacing:8
                KumareButton {text:shop.en?"Cancel":"Anuluj";onClicked:confirm.close()}
                KumareButton {visible:!!shop.selected?.url;iconName:"open_in_new";tip:shop.en?"Project page":"Strona moda";onClicked:Qt.openUrlExternally(shop.selected.url)}
                KumareButton {objectName:"storeInstall";brand:true;text:shop.en?"Install":"Zainstaluj";iconName:"download";enabled:!launcher.busy&&!shop.locked&&(!shop.selected?.url||!!shop.editions[edition.currentIndex])
                    onClicked:{confirm.close();if(shop.selected.url)launcher.call("store-download",[shop.targetKey,shop.provider,shop.selected.id,shop.editions[edition.currentIndex].id]);else launcher.call("store-install",[shop.targetKey,shop.selected.id])}}
            }
        }
    }
}
