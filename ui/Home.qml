// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

Item {
    id:home
    required property var launcher
    property alias backdrop:hero
    property alias play:play
    property alias versionButton:versionButton
    property alias profileButton:profileButton
    property alias picker:picker
    readonly property string sessionTime:{
        const t=launcher.currentSession?.seconds
        if(t===undefined || t===null)return ""
        const pad=n=>String(n).padStart(2,"0")
        return (t>=3600?Math.floor(t/3600)+":":"")+pad(Math.floor(t/60)%60)+":"+pad(t%60)
    }
    readonly property real u: Math.min(width/753,height/492,1.45)
    readonly property bool en:launcher.english
    readonly property var profile:launcher.byKey(launcher.game)
    readonly property string name:profile.custom?profile.title:(en?"No profile":"Bez profilu")
    readonly property bool launching:launcher.task==="game"
    onVisibleChanged:if (!visible) picker.close()
    function choose(versions) {
        if (launcher.busy) return
        launcher.tap()
        picker.versions=versions
        picker.open()
    }
    Silk {
        id:hero; property QtObject motionhero: KumareMotion { target:hero; dx:0; dy:9; zoom:.018; lag:0;  }
        width:parent.width;height:parent.height-167*home.u
        launcher:home.launcher;corner:Math.round(30*home.u)
        Reveal {target:hero;distance:9}
    }
    LiquidGlass {
        id:launchCard; property QtObject motionlaunchCard: KumareMotion { target:launchCard; dx:0; dy:-12; zoom:.02; lag:0;  }
        property bool dismissed:false
        readonly property bool warning:launcher.crashed && !dismissed
        Connections {
            target:launcher
            function onCurrentSessionChanged() {if(!launcher.crashed)launchCard.dismissed=false}
            function onGameChanged() {launchCard.dismissed=false}
        }
        readonly property string step:launcher.launchStep
        readonly property var assets:step.replace(/,/g,"").match(/(\d+)\s*\/\s*(\d+)/)
        x:18*home.u;y:x;width:hero.width-2*x;height:59*home.u
        opacity:home.launching || warning?1:0;visible:opacity>0
        Behavior on opacity {NumberAnimation {duration:160}}
        radius:15*home.u;denseGlass:true
        transform:Translate {y:(launchCard.opacity-1)*12*home.u}
        Glyph {
            x:16*home.u;anchors.verticalCenter:parent.verticalCenter
            text:home.launching?"deployed_code":"error_outline";font.pixelSize:24*home.u
        }
        KumareText {
            x:54*home.u;width:viewLog.x-x-12
            anchors.verticalCenter:parent.verticalCenter;font.pixelSize:14*home.u
            text:home.launching?(launcher.localize(launchCard.step)||(home.en?"Starting Minecraft…":"Uruchamiam Minecrafta…")):
                (home.en?"Minecraft exited with code ":"Minecraft zakończył działanie z kodem ")+(launcher.currentSession?.exit??"")
        }
        Rectangle {
            visible:home.launching && !!launchCard.assets
            anchors.bottom:parent.bottom;anchors.bottomMargin:9*home.u;x:54*home.u
            width:parent.width-x-viewLog.width-28*home.u;height:2*home.u;radius:2;color:"#35ffffff"
            Rectangle {
                height:parent.height;radius:2;color:launcher.accent
                width:launchCard.assets?parent.width*Number(launchCard.assets[1])/Number(launchCard.assets[2]):0
                Behavior on width {NumberAnimation {duration:125}}
            }
        }
        KumareButton {
            id:viewLog;anchors.right:parent.right;anchors.rightMargin:(dismiss.visible?53:10)*home.u;anchors.verticalCenter:parent.verticalCenter
            text:home.en?"View logs":"Pokaż logi";iconName:"terminal";size:13
            onClicked:launcher.navigate(2)
        }
        KumareButton {
            id:dismiss;visible:launchCard.warning && !home.launching
            anchors.right:parent.right;anchors.rightMargin:6*home.u;anchors.verticalCenter:parent.verticalCenter
            plain:true;iconName:"close";tip:home.en?"Dismiss":"Zamknij"
            onClicked:launchCard.dismissed=true
        }
    }
    LiquidGlass {
        id:bar; property QtObject motionbar: KumareMotion { target:bar; dx:0; dy:14; zoom:0; lag:30;  };frosted:true
        Reveal {target:bar;delay:55;distance:12}
        y:hero.height+14*home.u;width:parent.width;height:77*home.u
        radius:Math.round(26*home.u)
        Rectangle {x:profileButton.x+profileButton.width+3*home.u;height:36*home.u;width:1;color:"#20ffffff";anchors.verticalCenter:parent.verticalCenter}
    }
    component Selector:QQ.AbstractButton {
        id:selector
        property bool rightSide:false
        y:bar.y+7*home.u;height:bar.height-14*home.u
        hoverEnabled:true;focusPolicy:Qt.StrongFocus;enabled:!launcher.busy
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        background:LiquidGlass {
            subtle:true;radius:Math.round(18*home.u);hot:selector.hovered;down:selector.pressed;focused:selector.visualFocus
            visible:hot || focused || down
        }
        contentItem:Item {
            Glyph {
                x:14*home.u;anchors.verticalCenter:parent.verticalCenter
                text:selector.rightSide?"deployed_code":"folder_open";font.pixelSize:24*home.u;color:launcher.accent
            }
            Column {
                x:50*home.u;width:parent.width-x-38*home.u;anchors.verticalCenter:parent.verticalCenter
                KumareText {
                    text:selector.rightSide?(home.en?"GAME VERSION":"WERSJA GRY"):(home.en?"PROFILE":"PROFIL")
                    font.pixelSize:12*home.u;font.letterSpacing:.85*home.u;color:"#d1d1d8"
                }
                KumareText {
                    width:parent.width;text:selector.text;font.pixelSize:16*home.u;font.weight:Font.DemiBold
                    onTextChanged:if(visible && launcher.animate)changed.restart()
                    NumberAnimation {id:changed;target:parent;property:"opacity";from:.2;to:1;duration:220}
                }
            }
            Glyph {
                anchors.right:parent.right;anchors.rightMargin:12*home.u;anchors.verticalCenter:parent.verticalCenter
                text:"expand_more";font.pixelSize:21*home.u;color:"#dedee5"
                rotation:picker.visible&&picker.versions===selector.rightSide?180:0
                Behavior on rotation {NumberAnimation{duration:215;easing.type:Easing.OutCubic}}
            }
        }
    }
    Selector {
        id:profileButton; property QtObject motionprofileButton: KumareMotion { target:profileButton; dx:-12; dy:0; zoom:0; lag:50; watch:profileButton.text };x:7*home.u;width:(play.x-20*home.u)*.55
        text:home.name;Accessible.name:(home.en?"Profile ":"Profil ")+text
        onClicked:home.choose(false)
    }
    Selector {
        id:versionButton; property QtObject motionversionButton: KumareMotion { target:versionButton; dx:-8; dy:0; zoom:0; lag:70; watch:versionButton.text };x:profileButton.x+profileButton.width+7*home.u
        width:play.x-x-6*home.u;rightSide:true
        text:launcher.version+"  ·  "+(launcher.picked.vanilla?"Vanilla":launcher.picked.loader==="forge"?"Forge":launcher.picked.loader==="fabric"?"Fabric":"kumare");Accessible.name:(home.en?"Game version ":"Wersja gry ")+text
        onClicked:home.choose(true)
    }
    QQ.AbstractButton {
        id:play; property QtObject motionplay: KumareMotion { target:play; dx:12; dy:0; zoom:.045; lag:85; hot:play.hovered; lift:1.6; watch:play.text }
        x:home.width-width-10*home.u;y:bar.y+10*home.u
        width:204*home.u;height:bar.height-20*home.u
        hoverEnabled:true;focusPolicy:Qt.StrongFocus
        text:launcher.inGame?(home.en?"Live logs":"Logi na żywo"):
            home.en?(launcher.player?"Play":"Sign in"):(launcher.player?"Graj":"Zaloguj")
        Accessible.name:text
        enabled:!launcher.busy && launcher.items.length>0
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        Hint {visible:play.hovered;text:play.text+"  ·  Ctrl+Enter"}
        scale:pressed?.965:hovered?1.025:1
        Behavior on scale {NumberAnimation {duration:230;easing.type:Easing.OutBack}}
        background:LiquidGlass {
            radius:Math.round(16*home.u);branded:true;hot:play.hovered;down:play.pressed;focused:play.visualFocus
        }
        contentItem:Row {
            spacing:9*home.u
            leftPadding:Math.max(0,(width-symbol.width-title.width-spacing)/2)
            Glyph {
                id:symbol;anchors.verticalCenter:parent.verticalCenter
                text:home.launching?"progress_activity":launcher.inGame?"terminal":launcher.player?"play_arrow":"login"
                font.variableAxes:({"FILL":1});font.pixelSize:26*home.u;color:"#121212"
                RotationAnimator on rotation {running:home.launching&&home.visible;from:0;to:360;duration:900;loops:Animation.Infinite}
                SequentialAnimation on scale {
                    running:launcher.animate && home.visible && launcher.effects.pulse && play.enabled && !play.hovered
                    loops:Animation.Infinite
                    NumberAnimation {from:1;to:1.16;duration:750;easing.type:Easing.InOutSine}
                    NumberAnimation {to:1;duration:750;easing.type:Easing.InOutSine}
                }
            }
            KumareText {
                id:title;anchors.verticalCenter:parent.verticalCenter
                text:home.launching?(home.en?"Starting…":"Uruchamiam…"):play.text
                font.pixelSize:18*home.u;font.weight:Font.DemiBold;color:"#101010"
            }
        }
        onClicked:{launcher.tap();launcher.call("game")}
    }
    LiquidGlass {
        id:footer; property QtObject motionfooter: KumareMotion { target:footer; dx:0; dy:15; zoom:0; lag:95;  };frosted:true
        anchors.bottom:parent.bottom;width:parent.width;height:62*home.u;radius:Math.round(23*home.u)
        Reveal {target:footer;delay:165;distance:9}
        QQ.AbstractButton {
            width:parent.width/3;height:parent.height;hoverEnabled:true
            Accessible.name:home.en?"Account":"Konto"
            HoverHandler {cursorShape:Qt.PointingHandCursor}
            id:playerButton; property QtObject motionplayerButton: KumareMotion { target:playerButton; dx:-9; dy:0; zoom:0; lag:115; hot:playerButton.hovered; shift:3 }
            background:LiquidGlass {
                subtle:true;radius:footer.radius;hot:playerButton.hovered;focused:playerButton.visualFocus
                visible:hot || focused
            }
            contentItem:Item {
                PlayerFace {
                    x:16*home.u;anchors.verticalCenter:parent.verticalCenter;width:40*home.u;height:width
                    scale:playerButton.pressed?0.93:playerButton.hovered?1.09:1
                    Behavior on scale {NumberAnimation {duration:235;easing.type:Easing.OutBack}}
                    player:launcher.player;skin:launcher.look?.skin || ""
                }
                Column {
                    x:69*home.u;anchors.verticalCenter:parent.verticalCenter;width:parent.width-x-10;spacing:2*home.u
                    KumareText {width:parent.width;text:launcher.player||(home.en?"Sign in":"Zaloguj się");font.pixelSize:14*home.u;font.weight:Font.DemiBold}
                    KumareText {text:home.en?"Microsoft account":"Konto Microsoft";font.pixelSize:12*home.u;color:"#c9c9d1"}
                }
            }
            onClicked:launcher.navigate(1)
        }
        KumareText {
            anchors.centerIn:parent;font.pixelSize:14*home.u;font.weight:Font.DemiBold
            text:launcher.inGame?(home.en?"Playing":"W grze")+(home.sessionTime?"   "+home.sessionTime:""):
                 launcher.crashed&&!home.launching?(home.en?"Game stopped":"Gra przerwana"):home.launching?(home.en?"Starting…":"Uruchamiam…"):launcher.failed?(home.en?"Error":"Błąd"):
                 launcher.player?(home.en?"Ready":"Gotowy"):(home.en?"Signed out":"Wylogowano")
            color:"#eeeeee"
            Rectangle {
                visible:!launcher.crashed && !home.launching && (launcher.inGame || (!!launcher.player&&!launcher.failed))
                anchors.right:parent.left;anchors.rightMargin:10*home.u;anchors.verticalCenter:parent.verticalCenter
                width:6*home.u;height:width;radius:width/2;color:launcher.accent
                Rectangle {
                    anchors.centerIn:parent;width:parent.width*2.35;height:width;radius:width/2;color:Qt.alpha(launcher.accent,.19)
                    SequentialAnimation on scale {
                        running:launcher.animate&&visible&&!!launcher.player&&launcher.effects.pulse&&!launcher.inGame
                        loops:Animation.Infinite
                        NumberAnimation {from:0.76;to:1.28;duration:1300;easing.type:Easing.InOutSine}
                        NumberAnimation {from:1.28;to:0.76;duration:1300;easing.type:Easing.InOutSine}
                    }
                }
            }
        }
        Row {
            anchors.horizontalCenter:parent.horizontalCenter;anchors.horizontalCenterOffset:footer.width/3
            anchors.verticalCenter:parent.verticalCenter;spacing:9*home.u
            KumareButton {
                width:48*home.u;height:40*home.u;plain:true;iconSize:21*home.u
                iconName:"folder_open";tip:home.en?"Profile folder":"Folder profilu"
                enabled:!!launcher.folderUrl && !launcher.busy
                onClicked:Qt.openUrlExternally(launcher.folderUrl)
            }
            KumareButton {
                width:48*home.u;height:40*home.u;plain:true;iconSize:21*home.u
                iconName:"extension";tip:home.en?"Profile mods (Ctrl+M)":"Mody profilu (Ctrl+M)"
                enabled:!launcher.busy;onClicked:launcher.openMods()
            }
            KumareButton {
                width:48*home.u;height:40*home.u;plain:true;iconSize:21*home.u
                iconName:"terminal";tip:home.en?"Live logs (Ctrl+L)":"Logi na żywo (Ctrl+L)"
                onClicked:launcher.navigate(2)
            }
        }
    }
    QQ.Popup {
        id:picker
        property bool versions:true
        readonly property var entries:versions?launcher.versions:
            [{create:true,title:home.en?"+  New profile":"+  Nowy profil"}]
            .concat(home.profile.custom?[launcher.byKey("kumare:"+launcher.version)]:[])
            .concat(launcher.items.filter(it=>it.custom))
        width:Math.max((versions?342:286)*home.u,profileButton.width);height:Math.min(home.height*0.65,entries.length*58+16)
        x:versions?versionButton.x:0;y:versionButton.y-height-7
        padding:8;focus:true;modal:true
        QQ.Overlay.modal:Frost {modal:true;corner:home.launcher.corner}
        onOpened:{
            contentItem.currentIndex=Math.max(0,entries.findIndex(it=>it.key===launcher.game))
            contentItem.positionViewAtIndex(contentItem.currentIndex,ListView.Contain)
            contentItem.forceActiveFocus()
        }
        transformOrigin:Item.Bottom
        enter:Transition {
            NumberAnimation {property:"scale";from:0.9;to:1;duration:170;easing.type:Easing.OutCubic}
            NumberAnimation {property:"opacity";from:0;to:1;duration:130}
        }
        exit:Transition {NumberAnimation {property:"opacity";to:0;duration:85}}
        background:LiquidGlass {denseGlass:true;radius:14}
        contentItem:ListView {
            QQ.ScrollBar.vertical:QQ.ScrollBar {policy:QQ.ScrollBar.AsNeeded;width:6}
            clip:true;model:picker.entries;boundsBehavior:Flickable.StopAtBounds
            keyNavigationWraps:true
            Keys.onReturnPressed:if(currentItem)currentItem.clicked()
            Keys.onEnterPressed:if(currentItem)currentItem.clicked()
            delegate:QQ.AbstractButton {
                id:entry; property QtObject motionentry: KumareMotion { target:entry; dx:-8; dy:0; zoom:.01; lag:0; hot:entry.hovered; shift:4 }
                required property var modelData
                width:ListView.view.width;height:58;hoverEnabled:true
                readonly property bool selected:modelData.key===launcher.game
                text:modelData.create?modelData.title:picker.versions?modelData.key.split(":")[1]:
                     modelData.custom?modelData.title+"   ·   "+modelData.key.split(":")[1]:(home.en?"No profile":"Bez profilu")
                Accessible.name:text
                HoverHandler {cursorShape:Qt.PointingHandCursor}
                background:LiquidGlass {
                    radius:10;hot:entry.hovered;focused:entry.ListView.isCurrentItem
                    emphasized:entry.selected;visible:hot || focused || emphasized
                }
                contentItem:Item {
                    Rectangle {
                        x:10;width:36;height:36;radius:11;anchors.verticalCenter:parent.verticalCenter
                        color:entry.modelData.create?launcher.accent:"#15ffffff"
                        Glyph {
                            anchors.centerIn:parent;font.pixelSize:21
                            text:entry.modelData.create?"add":picker.versions?"deployed_code":entry.modelData.custom?"folder":"layers"
                            color:entry.modelData.create?"#151515":"#dedede"
                        }
                    }
                    Column {
                        x:58;width:parent.width-x-(entry.modelData.custom || picker.versions?76:36);anchors.verticalCenter:parent.verticalCenter
                        KumareText {
                            width:parent.width;font.pixelSize:14;font.weight:Font.DemiBold
                            text:entry.modelData.custom?entry.modelData.title:entry.modelData.create?(home.en?"New profile":"Nowy profil"):entry.text
                        }
                        KumareText {
                            visible:!entry.modelData.create;width:parent.width;font.pixelSize:11;color:"#b0b0b0"
                            text:entry.modelData.create?"":(picker.versions?(entry.modelData.vanilla?"Vanilla":"kumare")+"  ·  Java "+entry.modelData.major:entry.modelData.key.split(":")[1]+"  ·  "+(entry.modelData.loader||"kumare"))+
                                 "  ·  "+entry.modelData.ram+" GB RAM"+(launcher.sessions[entry.modelData.key]?.seconds!==undefined?(home.en?"  ·  Playing":"  ·  W grze"):"")
                        }
                    }
                }
                Glyph {anchors.right:parent.right;anchors.rightMargin:entry.modelData.custom || picker.versions?48:12;anchors.verticalCenter:parent.verticalCenter;visible:entry.selected;text:"check";font.pixelSize:19;color:launcher.accent}
                KumareButton {
                    visible:picker.versions || !!entry.modelData.custom;plain:true
                    anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter
                    iconName:picker.versions?"add":"edit";iconSize:19
                    tip:picker.versions?(home.en?"New modded profile":"Nowy profil z modami"):(home.en?"Edit profile":"Edytuj profil")
                    onClicked:{
                        const it=entry.modelData
                        const add=picker.versions
                        picker.close()
                        if(add)launcher.newModProfile(it.key.split(":")[1])
                        else launcher.editProfile(it)
                    }
                }
                onClicked:{
                    const it=modelData
                    picker.close();launcher.tap()
                    if(it.create) launcher.editProfile(null)
                    else launcher.select(it)
                }
            }
        }
    }
}
