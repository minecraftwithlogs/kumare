// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

QQ.Popup {
    id:menu
    required property var launcher
    required property var dashboard
    signal settingsSection(int section)
    readonly property bool en:launcher.english
    readonly property var actions:[
        ["palette",en?"Launcher themes":"Motywy launchera","Ctrl+T",()=>launcher.openThemes()],
        ["person",en?"Account":"Konto","Ctrl+3",()=>launcher.navigate(1)],
        ["deployed_code",en?"Change game version":"Zmień wersję gry","Ctrl+2",()=>{launcher.navigate(0);dashboard.choose(true)}],
        ["folder",en?"Switch profile":"Zmień profil","",()=>{launcher.navigate(0);dashboard.choose(false)}],
        ["add",en?"New profile":"Nowy profil","Ctrl+N",()=>launcher.editProfile(null)],
        ["storefront",en?"Mod store":"Sklep z modami","Ctrl+S",()=>launcher.navigate(5)],
        ["extension",en?"Mods":"Mody","Ctrl+M",()=>launcher.openMods()],
        ["terminal",en?"Live logs":"Logi na żywo","Ctrl+L",()=>launcher.navigate(2)],
        ["tune",en?"Profile settings":"Ustawienia profilu","Ctrl+4",()=>menu.settingsSection(0)],
        ["monitor",en?"Graphics and UI scale":"Grafika i skala interfejsu","",()=>menu.settingsSection(1)],
        ["volume_up",en?"Launcher & sound":"Launcher i dźwięk","",()=>menu.settingsSection(2)],
        ["wallpaper",en?"Wallpapers":"Tapety","",()=>menu.settingsSection(3)]
    ]
    function normalize(s){return s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g,"").replace(/ł/g,"l")}
    readonly property var matches:actions.filter(a=>normalize(a[1]).includes(normalize(query.text.trim())))
    function run(i){
        const action=matches[i]
        if(!action || launcher.busy)return
        close()
        action[3]()
    }
    width:Math.min(510,parent.width-72)
    x:Math.round((parent.width-width)/2);y:Math.round(parent.height*.14)
    height:76+list.height;modal:true;focus:true;padding:10
    onOpened:{query.text="";list.currentIndex=0;query.forceActiveFocus()}
    transformOrigin:Item.Top
    exit:Transition {
        NumberAnimation {property:"scale";to:.966;duration:140;easing.type:Easing.InCubic}
        NumberAnimation {property:"opacity";to:0;duration:135}
    }
    enter:Transition {
        NumberAnimation {property:"scale";from:.945;to:1;duration:260;easing.type:Easing.OutCubic}
        NumberAnimation {property:"opacity";from:0;to:1;duration:155}
    }
    background:LiquidGlass {radius:22;denseGlass:true}
    QQ.Overlay.modal:Frost {modal:true;corner:Window.window?.corner || 0}
    contentItem:Item {
        Glyph {x:12;y:13;text:"search";color:"#bbbbbb"}
        QQ.TextField {
    renderType: TextInput.NativeRendering; font.hintingPreference:Font.PreferVerticalHinting
            id:query; property QtObject motionquery: KumareMotion { target:query; dx:0; dy:-7; zoom:0; lag:0; hot:query.activeFocus; grow:.008 }
            x:46;width:parent.width-96;height:48
            background:null;color:"white";font.family:"Poppins";font.pixelSize:15
            placeholderText:menu.en?"Find an action…":"Wyszukaj akcję…";placeholderTextColor:"#999999"
            onTextChanged:list.currentIndex=0
            Keys.onDownPressed:list.incrementCurrentIndex()
            Keys.onUpPressed:list.decrementCurrentIndex()
            onAccepted:menu.run(list.currentIndex)
        }
        KumareButton {width:38;anchors.right:parent.right;y:4;iconName:"close";plain:true;tip:menu.en?"Close":"Zamknij";onClicked:menu.close()}
        Rectangle {y:49;width:parent.width;height:1;color:"#333333"}
        ListView {
            id:list; property QtObject motionlist: KumareMotion { target:list; dx:0; dy:8; zoom:0; lag:40;  };y:56;width:parent.width;height:Math.min(7,Math.max(1,count))*44
            Behavior on height {NumberAnimation {duration:170;easing.type:Easing.OutCubic}}
            model:menu.matches;clip:true;keyNavigationWraps:true
            boundsBehavior:Flickable.StopAtBounds
            QQ.ScrollBar.vertical:QQ.ScrollBar {}
            KumareText {visible:!list.count;anchors.centerIn:parent;text:menu.en?"No matching actions":"Brak pasujących akcji";color:"#aaaaaa"}
            delegate:QQ.AbstractButton {
                id:entry
                required property int index
                required property var modelData
                width:list.width;height:44;hoverEnabled:true
                Accessible.name:modelData[1]
                background:LiquidGlass {
                    radius:10;hot:entry.hovered;focused:entry.ListView.isCurrentItem
                    visible:hot || focused
                }
                contentItem:Item {
                    Glyph {x:12;anchors.verticalCenter:parent.verticalCenter;text:entry.modelData[0];font.pixelSize:19;color:menu.launcher.accent}
                    KumareText {x:48;anchors.verticalCenter:parent.verticalCenter;text:entry.modelData[1];font.pixelSize:14}
                    KumareText {anchors.right:parent.right;anchors.rightMargin:18;anchors.verticalCenter:parent.verticalCenter;text:entry.modelData[2];color:"#aaaaaa";font.pixelSize:12}
                }
                onClicked:menu.run(index)
            }
        }
    }
}
