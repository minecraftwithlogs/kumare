// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

Item {
    id:home
    readonly property int inset:Math.round(width*.072)
    readonly property int startY:Math.round(height*.49)-124
    readonly property int titleSize:Math.round(Math.min(width*.068,74))
    readonly property int span:Math.min(Math.round(width*.56),width-inset-(monitor.visible?monitor.width+60:60))
    readonly property int gutter:width>810?14:11
    readonly property bool moving:launcher.animate && launcher.effects.motionMode!==0
    required property var launcher
    required property var backdrop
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
    readonly property real u: Math.min(width/753,height/492,1.2)
    readonly property bool en:launcher.english
    readonly property var profile:launcher.byKey(launcher.game)
    readonly property string name:profile.custom?profile.title:(home.en?"Default":"Domyślny")
    readonly property bool launching:launcher.task==="game"
    onVisibleChanged:if (!visible) picker.close()
    function choose(versions) {
        if (launcher.busy) return
        launcher.cue(2)
        picker.versions=versions
        picker.open()
    }
    Rectangle {
        anchors.fill:parent;radius:launcher.corner;antialiasing:true
        gradient:Gradient {orientation:Gradient.Horizontal
            GradientStop{position:0;color:Qt.alpha(Qt.tint("#06070b",Qt.alpha(home.launcher.rawColor,.035)),0.9961)}
            GradientStop{position:.27;color:Qt.alpha(Qt.tint("#06070b",Qt.alpha(home.launcher.rawColor,.035)),0.9255)}
            GradientStop{position:.61;color:Qt.alpha(Qt.tint("#06070b",Qt.alpha(home.launcher.rawColor,.035)),0.3922)}
            GradientStop{position:1;color:Qt.alpha(Qt.tint("#06070b",Qt.alpha(home.launcher.rawColor,.035)),0.0745)}
        }
    }
    Rectangle {
        anchors.fill:parent;radius:launcher.corner;antialiasing:true
        gradient:Gradient {
            GradientStop{position:0;color:Qt.alpha(Qt.tint("#06070b",Qt.alpha(home.launcher.rawColor,.035)),0.9294)}
            GradientStop{position:.22;color:"#00080b13"}
            GradientStop{position:.72;color:"#00080b13"}
            GradientStop{position:1;color:Qt.alpha(Qt.tint("#06070b",Qt.alpha(home.launcher.rawColor,.035)),0.9608)}
        }
    }
    Rectangle {
        anchors.fill:parent;radius:launcher.corner;opacity:monitor.visible?1:0
        gradient:Gradient {orientation:Gradient.Horizontal
            GradientStop{position:.48;color:"transparent"}
            GradientStop{position:.72;color:Qt.alpha(Qt.tint("#0b0b0e",Qt.alpha(Window.window?.accent || "white",0.035)),0.94)}
            GradientStop{position:1;color:Qt.alpha(Qt.tint("#0b0b0e",Qt.alpha(Window.window?.accent || "white",0.03)),0.99)}
        }
        Behavior on opacity {enabled:home.moving;NumberAnimation {duration:185}}
    }
    Rectangle {
        visible:launcher.inGame && !home.launching
        x:home.inset;y:home.height-143
        width:sessionLabel.implicitWidth+32;height:32;radius:16;color:"#b0101012"
        KumareText {id:sessionLabel;anchors.centerIn:parent;font.pixelSize:12;text:(home.en?"Playing  ":"W grze  ")+home.sessionTime}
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
        x:home.inset;y:81;width:home.span;height:54*home.u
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
    Item {
        id:monitor
        anchors.right:parent.right;anchors.rightMargin:24;y:83;width:Math.max(220,Math.round(home.width*.25));height:home.height-160
        visible:launcher.effects.showMonitor
        readonly property bool compact:height<465
        readonly property int pad:compact?15:19
        readonly property var sample:launcher.systemData
        property var history:[]
        onSampleChanged:{
            if(!sample || sample.down==null){history=[];return}
            history=history.slice(-29).concat([sample])
        }
        function rate(n){
            if(n==null)return "—"
            if(launcher.effects.megabits)return (n/125000).toFixed(n>=1250000?1:2)+" Mbps"
            const units=["B/s","KB/s","MB/s","GB/s"]
            let k=0
            while(n>=1000&&k<3){n/=1000;k++}
            return n.toFixed(k===0||n>=100?0:1)+" "+units[k]
        }
        component Card: Rectangle {
            width:monitor.width;radius:0;color:"transparent"
        }
        component Meter:Item {
            id:meter
            required property string label
            required property string symbol
            property var level
            readonly property string field:label.toLowerCase()
            Canvas {
                x:70;y:2;width:parent.width-128;height:20
                property var series:monitor.history
                onSeriesChanged:requestPaint()
                onPaint:{
                    const c=getContext("2d");c.clearRect(0,0,width,height)
                    if(series.length<2||meter.level==null)return
                    c.lineWidth=1.35;c.strokeStyle="#b1b1bb";c.lineJoin="round";c.beginPath()
                    for(let i=0;i<series.length;i++){
                        let x=i*width/(series.length-1), y=height-2-(height-4)*(series[i][meter.field]||0)/100
                        if(i)c.lineTo(x,y);else c.moveTo(x,y)
                    }
                    c.stroke()
                }
            }
            HoverHandler {id:meterHover}
            Hint {
                visible:meterHover.hovered
                text:meter.label==="RAM"&&monitor.sample.total? (monitor.sample.used/1024).toFixed(1)+" / "+(monitor.sample.total/1024).toFixed(1)+" GiB":
                      (home.en?"Peak  ":"Szczyt  ")+Math.round(Math.max(meter.level||0,...monitor.history.map(p=>p[meter.field]||0)))+"%"
            }
            width:parent.width;height:parent.height/3
            Glyph {id:chip;text:meter.symbol;font.pixelSize:19;color:"#bfbfc6";y:3}
            KumareText {x:27;y:2;text:meter.label;font.pixelSize:14;font.weight:Font.Medium;color:"#d1d1d7"}
            KumareText {anchors.right:parent.right;text:meter.level==null?"—":Math.round(meter.level)+"%";font.pixelSize:16;font.weight:Font.DemiBold}
            Rectangle {
                y:monitor.compact?29:33;width:parent.width;height:5;radius:3;color:"#323237"
                Rectangle {
                    height:parent.height;radius:3;color:launcher.accent
                    width:parent.width*(meter.level||0)/100
                    Behavior on width {enabled:home.moving;NumberAnimation {duration:480;easing.type:Easing.OutCubic}}
                }
            }
        }
        Card {
            id:system;height:Math.round(parent.height*.51)
            KumareText {x:monitor.pad;y:monitor.pad-1;text:"System";font.pixelSize:17;font.weight:Font.DemiBold}
            KumareButton {
                anchors.right:parent.right;anchors.rightMargin:8;y:monitor.pad-6
                width:34;height:34;plain:true;iconName:"right_panel_close";iconSize:19
                tip:home.en?"Hide system monitor":"Ukryj monitor systemu"
                onClicked:{launcher.effects.showMonitor=false;launcher.effects.sync()}
            }
            Column {
                x:monitor.pad;y:monitor.compact?49:62;width:parent.width-2*x;height:parent.height-y
                Meter {label:"CPU";symbol:"memory";level:monitor.sample.cpu}
                Meter {label:"GPU";symbol:"developer_board";level:monitor.sample.gpu}
                Meter {label:"RAM";symbol:"memory_alt";level:monitor.sample.ram}
            }
        }
        component Transfer:Item {
            id:flow
            required property bool down
            property string field:down?"down":"up"
            width:parent.width;height:parent.height/2
            Glyph {text:flow.down?"south":"north";font.pixelSize:17;y:3;color:"#ceced4"}
            KumareText {x:21;y:2;text:flow.down?(home.en?"Download":"Pobieranie"):(home.en?"Upload":"Wysyłanie");font.pixelSize:12;color:"#c0c0c7"}
            KumareText {anchors.right:parent.right;y:1;font.pixelSize:monitor.compact?13:14;font.weight:Font.DemiBold;text:monitor.rate(monitor.sample[flow.field])}
            Canvas {
                id:graph;y:28;width:parent.width;height:parent.height-y-(monitor.compact?11:16)
                property var values:monitor.history.map(p=>p[flow.field])
                HoverHandler {id:inspect}
                Hint {visible:inspect.hovered&&graph.values.length>0;text:monitor.rate(graph.values[Math.max(0,Math.min(graph.values.length-1,Math.round(inspect.point.position.x/graph.width*(graph.values.length-1))))])}
                onValuesChanged:requestPaint()
                onPaint:{
                    const c=getContext("2d")
                    c.clearRect(0,0,width,height)
                    const peak=Math.max(1000,...values)*1.12
                    c.lineWidth=1;c.strokeStyle="#252528"
                    for(let k=1;k<=3;k++){c.beginPath();c.moveTo(0,Math.floor((height-2)*k/3)+.5);c.lineTo(width,Math.floor((height-2)*k/3)+.5);c.stroke()}
                    if(values.length<2)return
                    const start=0
                    c.beginPath()
                    for(let i=0;i<values.length;i++){
                        const px=start+i*width/Math.max(1,values.length-1),py=height-2-values[i]*(height-4)/peak
                        if(i===0)c.moveTo(px,py);else c.lineTo(px,py)
                    }
                    c.strokeStyle=flow.down?"#f6f6f8":"#aaaab4";c.lineWidth=1.6;c.lineJoin="round";c.stroke()
                    c.lineTo(width,height);c.lineTo(start,height);c.closePath()
                    const gradient=c.createLinearGradient(0,0,0,height)
                    gradient.addColorStop(0,"rgba(230,230,245,.25)");gradient.addColorStop(1,"rgba(230,230,245,.01)")
                    c.fillStyle=gradient;c.fill()
                    const last=height-2-values[values.length-1]*(height-4)/peak
                    c.beginPath();c.arc(width-2,last,2,0,Math.PI*2);c.fillStyle="#fafafa";c.fill()
                }
            }
        }
        Card {
            y:system.height+home.gutter;height:parent.height-y
            KumareText {x:monitor.pad;y:monitor.pad-1;text:home.en?"Network":"Sieć";font.pixelSize:17;font.weight:Font.DemiBold}
            QQ.AbstractButton {
                width:52;height:25;anchors.right:parent.right;anchors.rightMargin:44;y:monitor.pad-2
                id:units;hoverEnabled:true
                text:launcher.effects.megabits?"Mbps":"B/s"
                background:Rectangle {radius:8;color:units.hovered||units.visualFocus?"#36363b":"#202024"}
                contentItem:KumareText {text:units.text;font.pixelSize:11;color:"#dddddf";horizontalAlignment:Text.AlignHCenter}
                HoverHandler {cursorShape:Qt.PointingHandCursor}
                Hint {visible:units.hovered;text:home.en?"Switch network units":"Zmień jednostki transferu"}
                onClicked:{launcher.effects.megabits=!launcher.effects.megabits;launcher.effects.sync()}
            }
            KumareButton {anchors.right:parent.right;anchors.rightMargin:8;y:monitor.pad-6;plain:true;width:34;height:34;iconName:"arrow_outward";iconSize:19;tip:home.en?"Minecraft network":"Sieć Minecrafta";onClicked:launcher.navigate(7)}
            Column {
                x:monitor.pad;y:monitor.compact?49:61;width:parent.width-2*x;height:parent.height-y
                Transfer {down:true}
                Transfer {down:false}
            }
        }
    }
    QQ.AbstractButton {
        id:account;x:home.inset;y:home.height-84;width:Math.min(home.width*.29,248);height:56
        hoverEnabled:true;Accessible.name:home.en?"Account":"Konto";onClicked:launcher.navigate(1)
        background:Item {}
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        contentItem:Item {
            PlayerFace {width:36;height:36;anchors.verticalCenter:parent.verticalCenter;player:launcher.player;skin:launcher.accounts.active?"":(launcher.look?.skin||"")}
            Column {x:49;anchors.verticalCenter:parent.verticalCenter;width:parent.width-x
                KumareText {width:parent.width;text:launcher.player||(home.en?"Account":"Konto");font.pixelSize:14;font.weight:Font.DemiBold;color:account.hovered||account.visualFocus?home.launcher.accent:"white"}
                KumareText {text:launcher.player?(launcher.accounts.active?"Offline":"Premium"):(home.en?"Signed out":"Wylogowano");font.pixelSize:12;color:"#afb8cd"}
            }
        }
    }
    component ShortcutKey: KumareButton {
        id:keyButton
        property bool pinned:false
        plain:true
        width:text&&iconName?Math.max(92,implicitWidth):44
        height:44
        ink:hovered||visualFocus||pinned?accent:"#edeef5"
        onHoveredChanged:if(hovered)home.launcher.cue(1)
        background:Rectangle {
            radius:14
            color:keyButton.accent
            opacity:keyButton.down?.24:keyButton.hovered||keyButton.visualFocus?.15:keyButton.pinned?.1:0
            Behavior on opacity {enabled:home.moving; NumberAnimation{duration:155}}
        }
    }
    Row {
        anchors.right:parent.right;anchors.rightMargin:35;y:home.height-78;spacing:4
        ShortcutKey {iconName:"memory";text:launcher.heapGB+" GB";size:13;tip:home.en?"Memory settings":"Pamięć";onClicked:{launcher.navigate(3);launcher.openMemorySection()}}
        ShortcutKey {iconName:"monitoring";pinned:monitor.visible;tip:home.en?"System monitor":"Monitor systemu";onClicked:{launcher.cue(2);launcher.effects.showMonitor=!launcher.effects.showMonitor;launcher.effects.sync()}}
        ShortcutKey {iconName:launcher.sound?"volume_up":"volume_off";tip:home.en?"Menu sound":"Dźwięki";onClicked:{launcher.sound=!launcher.sound;launcher.tap()}}
        ShortcutKey {text:home.en?"EN":"PL";size:13;tip:home.en?"Polski":"English";onClicked:{launcher.english=!launcher.english;launcher.tap()}}
        ShortcutKey {iconName:"settings";tip:home.en?"Settings":"Ustawienia";onClicked:launcher.navigate(3)}
    }
    component Selector:QQ.AbstractButton {
        id:field
        property QtObject anim:KumareMotion {target:field;dx:-16;lag:field.version?90:35;hot:field.lit;shift:4}
        property bool version:false
        readonly property bool lit:hovered||visualFocus||(picker.visible&&picker.versions===version)
        x:home.inset;width:Math.min(home.span,caption.implicitWidth+55);height:version?42:home.titleSize*1.38
        hoverEnabled:true;enabled:!launcher.busy;focusPolicy:Qt.StrongFocus
        Accessible.name:(version?(home.en?"Game version":"Wersja gry"):(home.en?"Profile":"Profil"))+" "+text
        onClicked:home.choose(version)
        onHoveredChanged:if(hovered&&!picker.visible)launcher.cue(1)
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        Hint {visible:field.hovered;text:field.Accessible.name}
        background:Item {}
        contentItem:Item {
            KumareText {id:caption;text:field.text;anchors.verticalCenter:parent.verticalCenter
                width:Math.min(implicitWidth,field.width-45);font.pixelSize:field.version?17:home.titleSize
                font.weight:field.version?Font.Medium:Font.Bold;font.letterSpacing:field.version?0:-home.titleSize*.039
                color:field.lit?home.launcher.accent:field.version?"#c3cadb":"#fafbff"
                Behavior on color {ColorAnimation{duration:180}}
                onTextChanged:if(home.visible&&home.moving)swap.restart()
                NumberAnimation{id:swap;target:caption;property:"opacity";from:.18;to:1;duration:240}
            }
            Glyph {x:caption.width+(field.version?8:14);anchors.verticalCenter:parent.verticalCenter
                text:"keyboard_arrow_down";font.pixelSize:field.version?21:30;color:field.lit?home.launcher.accent:"#a4afc8"
                rotation:picker.visible&&picker.versions===field.version?180:0
                Behavior on rotation {enabled:home.moving;NumberAnimation {duration:190;easing.type:Easing.OutCubic}}}
        }
    }
    Row {x:home.inset+3;y:home.startY;spacing:10
        Glyph {text:"stacks";font.pixelSize:18;color:home.launcher.accent;anchors.verticalCenter:parent.verticalCenter}
        KumareText {text:home.en?"ACTIVE PROFILE":"AKTYWNY PROFIL";font.pixelSize:11;font.letterSpacing:2.1;font.weight:Font.DemiBold;color:home.launcher.accent;anchors.verticalCenter:parent.verticalCenter}
    }
    Selector {id:profileButton;y:home.startY+21;text:home.name}
    Selector {id:versionButton;version:true;y:profileButton.y+profileButton.height-5
        text:"Minecraft "+launcher.version+"   ·   "+(launcher.picked.vanilla?"Vanilla":launcher.picked.loader==="forge"?"Forge":launcher.picked.loader==="fabric"?"Fabric":"Kumare")}
    KumareButton {id:folderKey;x:play.x+play.width+14;y:play.y;width:play.height;height:play.height;plain:true;iconName:"folder_open";iconSize:25
        ink:hovered||visualFocus?accent:"white"
        onHoveredChanged:if(hovered)home.launcher.cue(1)
        background:Rectangle {
            radius:17
            color:folderKey.down?"#40ffffff":folderKey.hovered||folderKey.visualFocus?Qt.tint("#ea141319",Qt.alpha(folderKey.accent,.18)):"#1cffffff"
            Behavior on color {enabled:home.moving; ColorAnimation{duration:170}}
        }
        tip:home.en?"Profile folder":"Folder profilu";enabled:!!launcher.folderUrl&&!launcher.busy
        onClicked:{launcher.tap();Qt.openUrlExternally(launcher.folderUrl)}}
    QQ.AbstractButton {
        id:play
        property QtObject anim:KumareMotion {target:play;dy:14;lag:135;hot:play.hovered;lift:2}
        x:home.inset;y:versionButton.y+versionButton.height+31;width:Math.round(Math.min(home.width*.253,260));height:62
        onHoveredChanged:if(hovered&&!picker.visible)launcher.cue(1)
        hoverEnabled:true;focusPolicy:Qt.StrongFocus
        text:home.launching?(home.en?"Starting…":"Uruchamiam…"):launcher.inGame?(home.en?"Live logs":"Logi na żywo"):
            home.en?(launcher.player?"Play":"Sign in"):(launcher.player?"Graj":"Zaloguj")
        Accessible.name:text
        enabled:!launcher.busy && launcher.items.length>0
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        Hint {visible:play.hovered;text:play.text+"  ·  Ctrl+Enter"}
        scale:pressed?.974:hovered?1.013:1
        Behavior on scale {enabled:home.moving;NumberAnimation {duration:120;easing.type:Easing.OutCubic}}
        background:Rectangle {
            id:playFace;radius:17;antialiasing:true
            gradient:Gradient {
                orientation:Gradient.Horizontal
                GradientStop {position:0;color:Qt.tint(playFace.color,"#20ffffff")}
                GradientStop {position:1;color:playFace.color}
            }
            color:!play.enabled?"#848999":play.down?Qt.darker(home.launcher.accent,1.08):play.hovered||play.visualFocus?Qt.tint(home.launcher.accent,"#66ffffff"):home.launcher.accent
            Behavior on color {enabled:home.moving;ColorAnimation {duration:185}}
        }
        contentItem:Item {
            Row {
                anchors.centerIn:parent;spacing:play.hovered?14:8
                Behavior on spacing {enabled:home.moving;NumberAnimation {duration:220;easing.type:Easing.OutCubic}}
                Glyph {
                    anchors.verticalCenter:parent.verticalCenter
                    text:home.launching?"progress_activity":launcher.inGame?"terminal":launcher.player?"play_arrow":"login"
                    font.variableAxes:({"FILL":1});font.pixelSize:26;color:"#101012"
                    RotationAnimator on rotation {running:home.launching&&home.visible&&home.moving;from:0;to:360;duration:900;loops:Animation.Infinite}
                }
                KumareText {anchors.verticalCenter:parent.verticalCenter;text:play.text;font.pixelSize:18;font.weight:Font.DemiBold;color:"#101012"}
            }
        }
        onClicked:{launcher.cue(4);launcher.call("game")}
    }
    QQ.Popup {
        id:picker
        property bool versions:true
        readonly property var entries:versions?launcher.versions:
            [{create:true,title:home.en?"+  New profile":"+  Nowy profil"}]
            .concat(home.profile.custom?[launcher.byKey("kumare:"+launcher.version)]:[])
            .concat(launcher.items.filter(it=>it.custom))
        width:Math.min(home.span,408);height:Math.min(Math.floor((home.height-168)/58),entries.length)*58+16
        x:home.width-width-home.inset
        y:Math.round((home.height-height)/2)
        padding:8;focus:true;modal:true
        QQ.Overlay.modal:Item {}
        onOpened:{
            contentItem.currentIndex=Math.max(0,entries.findIndex(it=>it.key===launcher.game))
            contentItem.positionViewAtIndex(contentItem.currentIndex,ListView.Contain)
            contentItem.forceActiveFocus()
        }
        transformOrigin:Item.TopLeft
        enter:Transition {
            NumberAnimation {property:"scale";from:0.9;to:1;duration:170;easing.type:Easing.OutCubic}
            NumberAnimation {property:"opacity";from:0;to:1;duration:130}
        }
        exit:Transition {NumberAnimation {property:"opacity";to:0;duration:85}}
        background:Rectangle {color:Qt.alpha(Qt.tint("#0b0b0e",Qt.alpha(Window.window?.accent || "white",0.073)),1);radius:17}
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
                     modelData.custom?modelData.title+"   ·   "+modelData.key.split(":")[1]:(home.en?"Default":"Domyślny")
                Accessible.name:text
                HoverHandler {cursorShape:Qt.PointingHandCursor}
                background:Rectangle {
                    radius:11;color:entry.hovered||entry.ListView.isCurrentItem?Qt.alpha(Qt.tint("#0b0b0e",Qt.alpha(Window.window?.accent || "white",0.17)),1):entry.selected?Qt.alpha(Qt.tint("#0b0b0e",Qt.alpha(Window.window?.accent || "white",0.134)),1):"transparent"
                    Behavior on color {enabled:home.moving;ColorAnimation{duration:135}}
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
                                 "  ·  "+(entry.modelData.ram || ("Auto · "+launcher.autoMiB/1024))+" GB RAM"+(launcher.sessions[entry.modelData.key]?.seconds!==undefined?(home.en?"  ·  Playing":"  ·  W grze"):"")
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
                    picker.close();launcher.cue(3)
                    if(it.create) launcher.editProfile(null)
                    else launcher.select(it)
                }
            }
        }
    }
}
