import QtQuick
import QtCore
import QtQuick.Controls as QQ

    Window {
        id: win
        property alias glassTexture:glassTexture
        Messages {id:messages}
        function localize(value) {return english?messages.english(value):value}
        FontLoader { source:"art/fonts/MaterialSymbolsRounded.ttf" }
        FontLoader { source:"art/fonts/Poppins-Bold.ttf" }
        FontLoader { source:"art/fonts/Poppins-SemiBold.ttf" }
        FontLoader { source:"art/fonts/Poppins-Medium.ttf" }
        title: "kumare"
        readonly property bool systemCorners:false
        readonly property real corner: systemCorners || visibility===Window.Maximized ? 0 : Math.min(34,height*0.046)
        readonly property bool animate: active && visibility!==Window.Minimized && task!=="game" && !monitoring
        visible: true
        width: 996; height: 716
        minimumWidth: 860; minimumHeight: 575
        flags: Qt.Window | Qt.FramelessWindowHint
        color: systemCorners ? "#090909" : "transparent"
        onClosing: Qt.quit()
        property var items: []
        property string game: "geni:26.2"
        property string soul: "soul"
        readonly property int loginPage: 6
        property int page: loginPage
        property alias effects:preferences
        property alias sound: preferences.sound
        property alias english: preferences.english
        Settings {
            id:preferences
            location:menuFile
            property bool sound:false
            property bool gameSounds:true
            property bool english:false
            property int wallpaper:0
            property int theme:0
            property bool pulse:true
        }
        readonly property var tones:["#eeeeee","#ff99cb","#85baff","#c2a0ff","#75e5c4","#ffbf74"]
        property color accent:tones[preferences.theme] || tones[0]
        Behavior on accent {ColorAnimation {duration:320;easing.type:Easing.InOutCubic}}
        readonly property color surface:Qt.tint("#171717",Qt.alpha(accent,preferences.theme?.065:0))
        function setTheme(i){
            if(i<0||i>=tones.length)return
            preferences.theme=i
            preferences.sync()
            tap()
        }
        function openThemes(){themes.open()}
        ThemePicker {id:themes;launcher:win;parent:win.contentItem}
        function tap() {
            if (sound) helper.tap()
        }
        function navigate(target) {
            tap()
            if (!busy && target!==page) {engineNote="";engineError=false}
            if (target===4) openMods()
            else page=target
        }
        onPageChanged:{
            if (visibility===Window.Maximized) return
            if (page!==loginPage && width===996 && height===716) {width=916;height=576}
            else if (page===loginPage && width===916 && height===576) {width=996;height=716}
        }
        property bool busy: true
        property int memory: 4
        property string version: "1.21.11"
        property string folderUrl: ""
        property string player: ""
        property var look: null
        onPlayerChanged:if (!player) look=null
        property var sessions: ({})
        readonly property var currentSession:sessions[game] || null
        readonly property bool inGame:currentSession!==null && currentSession.exit===undefined
        readonly property bool crashed:currentSession!==null && currentSession.exit!==undefined
        readonly property bool monitoring:Object.values(sessions).some(session=>session.exit===undefined)
        property string launchStep:""
        Timer {
            interval:1000;repeat:true
            running:win.monitoring && helper.running && !win.busy
            onTriggered:helper.write(JSON.stringify(["sessions"])+"\n")
        }
        property var mods: []
        property double sessionDeadline: 0
        property bool remembered: false
        property bool rememberNext: true
        readonly property bool needsCode: !player && !remembered
        Timer {
            interval: 1000; repeat: true; running: !!win.player
            onTriggered: if (!win.busy && Date.now() >= win.sessionDeadline) {
                win.player=""
                if (win.remembered) win.call("refresh",[])
                else {
                    win.engineError=false
                    win.page=win.loginPage
                    win.engineNote=(win.english?"Session expired. Sign in again.":"Sesja wygasła. Zaloguj się ponownie.")
                    win.call("list")
                }
            }
        }
        property string deviceCode: ""
        property string verificationUri: ""
        property bool customApp: false
        property bool clientLoaded: false
        property double codeDeadline: 0
        property int remaining: 0
        function beginLogin() {
            if (customApp && !clientId.text.trim()) { page=1; return }
            call("login",[customApp?clientId.text.trim():"",rememberNext])
        }
        function cancelLogin() {
            if(task==="login" && !cancelling) {cancelling=true;helper.stop()}
        }
        function clearCode() {
            deviceCode="";verificationUri="";remaining=0;codeDeadline=0
        }
        Timer {
            interval:500;repeat:true;running:win.deviceCode!==""
            onTriggered:{
                win.remaining=Math.max(0,Math.ceil((win.codeDeadline-Date.now())/1000))
                if (!win.remaining) win.clearCode()
            }
        }
        property string task: ""
        property bool cancelling: false
        property string engineNote: ""
        property bool engineError: false
        property bool failed: false
        property string note: ""
        readonly property bool small: height < 660
        readonly property var picked: byKey(game)
        readonly property var versions: items.filter(it=>it.key.startsWith("geni:"))
        readonly property bool shortcuts: task!=="login" && !home.picker.visible && !profileDialog.visible && !quick.visible && !themes.visible
        function editProfile(item) {profileDialog.edit(item)}
        QuickActions {
            id:quick;parent:win.contentItem;launcher:win;dashboard:home
            onSettingsSection:section=>{win.navigate(3);enginePanel.jumpTo(section)}
        }
        Shortcut {enabled:win.shortcuts;sequence:"Ctrl+T";onActivated:win.openThemes()}
        Shortcut {enabled:win.shortcuts && win.page!==win.loginPage && !win.busy;sequence:"Ctrl+K";onActivated:quick.open()}
        Shortcut {enabled:win.shortcuts && win.page===0 && home.play.enabled;sequences:["Ctrl+Return","Ctrl+Enter"];onActivated:home.play.clicked()}
        ProfileDialog {id:profileDialog;launcher:win;parent:win.contentItem}
        property string modKey: ""
        property string modFolder: ""
        function importJars(key,files) {
            if (busy || !byKey(key).geni || !files.length) return
            call("mod-import",[key,files])
            if (task==="mod-import") note=english?"Checking mods…":"Sprawdzam mody…"
        }
        function openMods(key) {
            if (busy) return
            const choice=key || game
            if (modKey!==choice) {mods=[];modFolder=""}
            modKey=choice
            page=4
            call("mods",[choice])
        }
        onEnglishChanged:{engineNote="";note=""}
        Shortcut { enabled:win.shortcuts && win.page===0 && !win.busy; sequence:"Ctrl+N";onActivated:win.editProfile(null) }
        Shortcut { enabled:win.shortcuts; sequence: "Ctrl+L"; onActivated:win.navigate(2) }
        Shortcut { enabled:win.shortcuts; sequence: "Ctrl+M"; onActivated:win.openMods() }
        Repeater {
            model: 3
            Item {
                required property int index
                Shortcut {
                    sequence: String(index+1)
                    enabled: win.page===0 && win.shortcuts && !win.busy && win.versions.length===3
                    onActivated: win.select(win.versions[index])
                }
            }
        }
        function byKey(k) {
            return items.find(it=>it.key===k) || {title:"kumare",detail:(win.english?"Loading profiles…":"Wczytuję profile…"),art:"valley",info:""}
        }
        property bool videoChange:false
        function call(action, params) {
            if (busy) return
            if(action==="mods") page=4
            if (action==="game" && inGame) {navigate(2);return}
            if (action==="game") launchStep=""
            if (action==="game" && !player) {
                page=loginPage
                engineNote=""
                engineError=false
                return
            }
            if (!helper.running) { busy=true;helper.start("serve");return }
            busy=true
            task=action
            videoChange=action==="video" && params.length>1
            if (action==="login") {
                page=loginPage
                clearCode()
                engineError=false
                engineNote=(win.english?"Connecting to Microsoft…":"Łączę z Microsoft…")
            }
            hideNote.stop()
            failed=false
            note=""
            helper.write(JSON.stringify([action].concat(params || [game,soul,game]))+"\n")
        }
        function select(it) {
            if(busy) return
            if (!it || it.kind!=="game") return
            if (game!==it.key) {
                game=it.key
                engineNote="";engineError=false
            }
            page=0
            call("choose")
        }
        function feedback(t,err) {
            note=t; failed=err
            if (t) hideNote.restart()
        }
        Connections {
            target:helper
            function onLine(data) {
                    try {
                        const obj=JSON.parse(data)
                        if (obj.sessions) {
                            win.sessions=obj.sessions
                            if (!obj.items) return
                        }
                        if (obj.video) {
                            videoPanel.receive(obj)
                            if (win.videoChange) win.engineNote=win.english?"Graphics saved":"Zapisano grafikę"
                            win.engineError=false;win.busy=false;win.task=""
                            return
                        }
                        if (obj.mods) {
                            win.mods=obj.mods;win.modFolder=obj.folder;win.modKey=obj.game
                            if (win.task==="mod-import") {
                                modsPanel.resetSearch()
                                if (win.page===3 || win.page===1) win.engineNote=""
                            }
                            if (obj.message) win.feedback(obj.message,false)
                            win.busy=false;win.task=""
                            return
                        }
                        if (obj.progress) {
                            if (win.task==="game") {win.launchStep=obj.progress;return}
                            if (obj.code) {
                                win.verificationUri=obj.verificationUri
                                win.remaining=obj.expiresIn
                                win.codeDeadline=Date.now()+win.remaining*1000
                                win.deviceCode=obj.code
                            } else if (obj.code==="") win.clearCode()
                            win.engineNote=obj.progress
                            win.engineError=false
                            win.note=win.page===3 || win.task==="login" || win.task==="refresh" ? "" : obj.progress
                            return
                        }
                        win.clearCode()
                        const restore = obj.remembered && !obj.player && ["","restart","list"].includes(win.task)
                        if (obj.items) {
                            win.remembered=obj.remembered
                            win.items=obj.items
                            win.game=obj.game; win.soul=obj.soul;
                            win.memory=obj.ram;win.version=obj.version;win.folderUrl=obj.folder;win.sessionDeadline=Date.now()+obj.sessionSeconds*1000;win.player=obj.player
                            // Recreate the two image requests on a manual retry, even for unchanged URLs.
                            if (win.task==="reload-appearance") win.look=null
                            if (!obj.player || !win.look || ["login","refresh"].includes(win.task))
                                win.look=obj.appearance || null
                            if (!win.clientLoaded || win.task==="login") {
                                clientId.text=obj.client;win.customApp=!!obj.client;win.clientLoaded=true
                            }
                        }
                        if (win.task.startsWith("profile-")) {
                            if (obj.error) profileDialog.problem=win.localize(obj.message)
                            else {profileDialog.close();win.page=0}
                        }
                        if (obj.player && win.page===win.loginPage) win.page=0
                        if (win.task==="logout" && !obj.error) win.page=win.loginPage
                        if (((win.page===3 || win.page===1) && win.task!=="list") || obj.error || ["verify","login","logout","settings"].includes(win.task)) {
                            win.engineNote=obj.message;win.engineError=obj.error
                        }
                        if (win.task==="graphics" && !obj.error && enginePanel.shown) enginePanel.refreshVideo()
                        if (win.task==="restart" && !obj.error) win.engineNote=(win.english?"Sign-in canceled.":"Anulowano logowanie.")
                        win.feedback((win.task==="game" && !obj.error)||profileDialog.visible||win.page===3||win.page===1||(!obj.error&&["login","refresh","logout"].includes(win.task))?"":obj.message, obj.error)
                        if (restore) {
                            win.busy=false
                            win.call("refresh",[])
                            return
                        }
                    } catch(e) { win.feedback((win.english?"Could not read the launcher response.":"Nie udało się odczytać odpowiedzi launchera."),true) }
                    win.busy=false
                    win.task=""
            }
            function onExited(code) {
                win.player="";win.sessions={};win.clearCode();win.busy=false;win.task=""
                if(win.cancelling) {win.cancelling=false;win.busy=true;win.task="restart";win.engineNote=(win.english?"Sign-in canceled.":"Anulowano logowanie.");restart.start()}
                else win.feedback((win.english?"Lost connection to the launcher. Click again to reconnect.":"Utracono połączenie z launcherem. Kliknij ponownie, aby się połączyć."),true)
            }
        }
        Timer { id:restart;interval:100;onTriggered:helper.start("serve") }
        Timer { id:hideNote; interval:5000; onTriggered:win.note="" }
        Shortcut { enabled:win.shortcuts; sequence: "Ctrl+4"; onActivated: win.page=3 }
        Shortcut {
            enabled: win.shortcuts
            sequence: "Escape"
            onActivated: if(win.task==="login") win.cancelLogin();else win.page=0
        }
        Shortcut { enabled:win.shortcuts; sequence: "Ctrl+1"; onActivated: win.page=0 }
        Shortcut { enabled:win.shortcuts && win.page===0; sequence:"Ctrl+2"; onActivated:home.choose(true) }
        Shortcut { enabled:win.shortcuts; sequence:"Ctrl+3"; onActivated:win.page=1 }
        Rectangle {
            id:screen
            anchors.fill:parent
            color:win.page===win.loginPage?"transparent":Qt.tint("#090909",Qt.alpha(win.accent,preferences.theme?.048:0))
            radius:win.corner
            Rectangle {
                id:ambient;anchors.fill:parent;radius:win.corner
                visible:win.page!==win.loginPage
                gradient:Gradient {
                    GradientStop {position:0;color:Qt.tint("#0b0b0d",Qt.alpha(win.accent,.065))}
                    GradientStop {position:1;color:"#09090b"}
                }
            }
            ShaderEffectSource {
                id:glassTexture
                sourceItem:GraphicsInfo.api===GraphicsInfo.Software?null:
                    win.page===win.loginPage?loginView.backdrop:win.page===0?home.backdrop:ambient
                width:sourceItem?.width || 1;height:sourceItem?.height || 1
                textureSize:Qt.size(Math.max(1,Math.ceil(width/4)),Math.max(1,Math.ceil(height/4)))
                visible:false;smooth:true
            }
            Login {
                id:loginView
                anchors.fill:parent;visible:win.page===win.loginPage
                launcher:win
                onSignIn:win.beginLogin()
                onCancelSignIn:win.cancelLogin()
            }
            Sidebar {
                id:rail
                visible:win.page!==win.loginPage
                width:Math.min(148,Math.round(win.width*0.1245));height:parent.height
                launcher:win
            }
            Item {
                id:header
                visible:win.page!==win.loginPage
                x:rail.width;width:parent.width-x;height:Math.min(84,Math.round(win.height*0.1094))
                MouseArea {
                    anchors.fill:parent
                    onPressed:win.startSystemMove()
                    onDoubleClicked:win.visibility===Window.Maximized?win.showNormal():win.showMaximized()
                }
                Action {
                    x:24;anchors.verticalCenter:parent.verticalCenter;plain:true
                    iconName:"search";iconSize:19;size:13;ink:"#cacaca"
                    text:win.english?"Quick actions":"Szybkie akcje"
                    enabled:!win.busy;onClicked:quick.open()
                    id:quickButton
                }
                Rectangle {
                    anchors.left:quickButton.right;anchors.verticalCenter:parent.verticalCenter
                    width:54;height:23;radius:6;color:"#171717";border.color:"#333333"
                    Label {anchors.centerIn:parent;text:"Ctrl K";font.pixelSize:11;color:"#bdbdbd"}
                }
                Row {
                    anchors.right:parent.right;anchors.rightMargin:13;anchors.verticalCenter:parent.verticalCenter;spacing:2
                    Action {width:40;plain:true;iconName:"palette";iconSize:21;ink:win.accent;tip:win.english?"Themes (Ctrl+T)":"Motywy (Ctrl+T)";onClicked:win.openThemes()}
                    Action {width:40;plain:true;iconName:"remove";iconSize:19;ink:"#bfbfbf";tip:win.english?"Minimize":(win.english?"Minimize":"Minimalizuj");onClicked:win.showMinimized()}
                    Action {width:40;plain:true;iconName:win.visibility===Window.Maximized?"close_fullscreen":"open_in_full";iconSize:16;ink:"#bfbfbf";tip:win.visibility===Window.Maximized?(win.english?"Restore":"Przywróć"):(win.english?"Maximize":"Maksymalizuj");onClicked:win.visibility===Window.Maximized?win.showNormal():win.showMaximized()}
                    Action {width:40;plain:true;iconName:"close";iconSize:18;ink:"#bfbfbf";tip:win.english?"Close":(win.english?"Close":"Zamknij");onClicked:Qt.quit()}
                }
            }
            Home {
                id:home;visible:win.page===0
                x:rail.width+24;y:header.height;width:parent.width-x-25;height:parent.height-y-21
                launcher:win
            }
            Scene {
                shown:win.page===2
                x:home.x;width:home.width;y:header.height;height:home.height
                Loader {
                    id:logLoader
                    anchors.fill:parent
                    active:win.page===2 && !!win.picked.geni
                    sourceComponent:LiveLogs {launcher:win}
                }
            }
            Scene {
                shown:win.page===4
                x:home.x; width:home.width; y:header.height;height:home.height
                Mods {id:modsPanel;launcher:win;anchors.fill:parent}
            }
            Scene {
                id:enginePanel
                shown:win.page===3
                x:home.x;width:home.width;y:header.height;height:home.height
                property bool pendingVideo:false
                function refreshVideo() {
                    pendingVideo=true
                    Qt.callLater(loadVideo)
                }
                function loadVideo() {
                    if (!pendingVideo || !shown || win.busy || !win.items.length) return
                    pendingVideo=false
                    videoPanel.load()
                }
                function jumpTo(section) {
                    const heading=[profileHeading,graphicsHeading,menuHeading,wallHeading][section]
                    if (heading) settingsScroll.scrollTo(heading.y)
                }
                onShownChanged:{
                    if (shown) {
                        win.engineNote=""
                        settingsScroll.contentY=0
                        refreshVideo()
                    } else {
                        glide.stop()
                        pendingVideo=false
                    }
                }
                Connections {
                    target:win
                    function onBusyChanged() {if(!win.busy && enginePanel.pendingVideo)Qt.callLater(enginePanel.loadVideo)}
                    function onGameChanged() {if(enginePanel.shown)enginePanel.refreshVideo()}
                    function onActiveFocusItemChanged() {
                        const item=win.activeFocusItem
                        if (!enginePanel.shown || !item || !item.visualFocus) return
                        let ancestor=item
                        while (ancestor && ancestor!==settingsStack) ancestor=ancestor.parent
                        if (!ancestor) return
                        const top=item.mapToItem(settingsStack,0,0).y
                        const bottom=top+item.height
                        if (top<settingsScroll.contentY) settingsScroll.scrollTo(top-16)
                        else if (bottom>settingsScroll.contentY+settingsScroll.height)
                            settingsScroll.scrollTo(bottom-settingsScroll.height+16)
                    }
                }
                Label {
                    id:settingsTitle
                    text:win.english?"Settings":"Ustawienia"
                    font.pixelSize:30;font.weight:Font.Bold;font.letterSpacing:-.9
                }
                Label {
                    anchors.left:settingsTitle.right;anchors.leftMargin:18
                    anchors.right:themeAction.left;anchors.rightMargin:12
                    height:44;maximumLineCount:2;wrapMode:Text.WordWrap
                    horizontalAlignment:Text.AlignRight;font.pixelSize:12
                    color:win.engineError?"#ffaaaa":win.accent
                    text:win.localize(win.engineNote)
                }
                Action {
                    id:themeAction;anchors.right:parent.right
                    text:win.english?"Theme":"Motyw";iconName:"palette";ink:win.accent;size:13
                    onClicked:win.openThemes()
                }
                component SectionTitle:Row {
                    required property string icon
                    required property string title
                    width:parent.width;height:34;spacing:10
                    Glyph {text:parent.icon;color:win.accent;font.pixelSize:23;anchors.verticalCenter:parent.verticalCenter}
                    Label {text:parent.title;font.weight:Font.DemiBold;font.pixelSize:20;anchors.verticalCenter:parent.verticalCenter}
                }
                Flickable {
                    id:settingsScroll
                    y:56;width:parent.width;height:parent.height-y
                    clip:true;contentWidth:width;contentHeight:settingsStack.height+24
                    flickableDirection:Flickable.VerticalFlick
                    boundsBehavior:Flickable.StopAtBounds
                    onMovementStarted:glide.stop()
                    function scrollTo(y) {
                        cancelFlick()
                        glide.stop()
                        glide.to=Math.max(0,Math.min(y,contentHeight-height))
                        glide.start()
                    }
                    NumberAnimation {
                        id:glide;target:settingsScroll;property:"contentY"
                        duration:290;easing.type:Easing.OutCubic
                    }
                    QQ.ScrollBar.vertical:QQ.ScrollBar {
                        policy:QQ.ScrollBar.AlwaysOn
                        width:8;padding:1;minimumSize:.06
                        onPressedChanged:if(pressed)glide.stop()
                        contentItem:Rectangle {
                            implicitWidth:6;radius:3
                            color:Qt.alpha(win.accent,parent.pressed?.9:parent.hovered?.7:.37)
                            Behavior on color {ColorAnimation {duration:150}}
                        }
                    }
                    Column {
                        id:settingsStack
                        width:Math.min(1040,settingsScroll.width-19)
                        x:Math.round((settingsScroll.width-19-width)/2)
                        spacing:12
                        SectionTitle {id:profileHeading;icon:"deployed_code";title:win.english?"Minecraft profile":"Profil Minecraft"}
                        ProfileSettings {id:settingsProfile;launcher:win;width:parent.width;height:204}
                        Item {width:1;height:2}
                        SectionTitle {id:graphicsHeading;icon:"monitor";title:win.english?"Graphics & performance":"Grafika i wydajność"}
                        VideoSettings {id:videoPanel;launcher:win;width:parent.width;height:implicitHeight}
                        Item {width:1;height:2}
                        SectionTitle {id:menuHeading;icon:"tune";title:win.english?"Launcher & sound":"Launcher i dźwięk"}
                        LiquidGlass {
                            width:parent.width;height:64;radius:16
                            Glyph {x:16;anchors.verticalCenter:parent.verticalCenter;text:"language";color:win.accent;font.pixelSize:21}
                            Label {x:47;anchors.verticalCenter:parent.verticalCenter;text:win.english?"Language":"Język";font.weight:Font.DemiBold}
                            Row {
                                anchors.right:parent.right;anchors.rightMargin:12;anchors.verticalCenter:parent.verticalCenter;spacing:6
                                Action {text:"Polski";size:13;brand:!win.english;onClicked:win.english=false}
                                Action {text:"English";size:13;brand:win.english;onClicked:win.english=true}
                            }
                        }
                        Appearance {
                            id:appearance;launcher:win;width:parent.width;height:implicitHeight
                        }
                        Item {width:1;height:2}
                        SectionTitle {id:wallHeading;icon:"wallpaper";title:win.english?"Wallpapers":"Tapety"}
                        Wallpapers {
                            id:wallpapers;launcher:win;width:parent.width;height:Math.round(width*.39)
                        }
                        Label {
                            width:parent.width;wrapMode:Text.WordWrap;font.pixelSize:13;color:"#bdbdc7"
                            text:win.english?"Restart Minecraft to apply the new wallpaper in game.":"Uruchom Minecrafta ponownie, żeby zmienić tapetę w grze."
                        }
                    }
                }
            }
            Scene {
                id:accountPanel;shown:win.page===1
                x:home.x;width:home.width;y:header.height;height:home.height
                readonly property int inset:24
                Label {text:(win.english?"Account":"Konto");font.pixelSize:30;font.weight:Font.Bold}
                Action {
                    anchors.right:parent.right;visible:!!win.player;enabled:!win.busy
                    iconName:"refresh";size:14
                    text:win.task==="reload-appearance"?(win.english?"Refreshing…":"Odświeżam…"):(win.english?"Refresh":"Odśwież")
                    onClicked:win.call("reload-appearance",[])
                }
                Loader {
                    id:accountView
                    Reveal {target:accountView;delay:95;distance:12}
                    active:accountPanel.shown && !!win.player && !!win.look
                    anchors.right:parent.right;y:60;height:accountInfo.height
                    width:Math.min(420,Math.round(parent.width*0.415))
                    sourceComponent:AccountPreview {profile:win.look;english:win.english}
                }
                LiquidGlass {
                    id:accountInfo
                    Reveal {target:accountInfo;delay:45;distance:10}
                    y:60;width:parent.width-(win.player && win.look?accountView.width+14:0)
                    height:parent.height-y-(win.engineNote?54:0)
                    Rectangle {
                        anchors.bottom:parent.bottom;anchors.left:parent.left;anchors.right:parent.right
                        anchors.margins:accountPanel.inset
                        visible:win.task!=="login" && parent.height-accountColumn.height-2*accountPanel.inset>height+10
                        height:Math.max(70,keyHint.implicitHeight+24);radius:12;color:"#121212";border.color:"#252525"
                        Glyph {x:16; anchors.verticalCenter:parent.verticalCenter; text:"shield_lock"; color:"#b2b2b2"; font.pixelSize:25}
                        Label {
                            id:keyHint;x:55;width:parent.width-x-14;anchors.verticalCenter:parent.verticalCenter
                            text:win.remembered || (win.needsCode && win.rememberNext)
                                ? (win.english?"kumare uses the system keyring to refresh your session. Signing out removes saved access.":"kumare używa systemowego magazynu kluczy do odnawiania sesji. Wylogowanie usuwa zapisany dostęp.")
                                : (win.english?"This session ends when you close the launcher or your game access expires.":"Ta sesja wygaśnie po zamknięciu launchera lub po upływie czasu dostępu do gry.")
                            font.pixelSize:13;color:"#c7c7c7";wrapMode:Text.WordWrap
                        }
                    }
                    radius:18
                    Column {
                        x:accountPanel.inset;y:x;width:parent.width-2*x;spacing:win.small?10:17
                        id:accountColumn
                        Row {
                            spacing:10
                            PlayerFace {width:32;height:32;player:win.player;skin:win.look?.skin || ""}
                            Label {text:win.player||(win.english?"Microsoft account":"Konto Microsoft");font.pixelSize:21;font.weight:Font.Bold;anchors.verticalCenter:parent.verticalCenter}
                        }
                        Label {
                            width:parent.width;wrapMode:Text.WordWrap;lineHeight:1.12;color:"#cacaca";font.pixelSize:win.small?13:15
                            text:win.player?(win.english?"Your Microsoft account is connected. You have access to Minecraft Java.":"Konto Microsoft jest połączone. Masz dostęp do Minecraft Java."):
                                win.task==="refresh"?(win.english?"Refreshing Microsoft session…":"Odnawiam sesję Microsoft…"):
                                win.remembered?(win.english?"This device remembers your account. Try reconnecting to Microsoft.":"Konto jest zapamiętane. Spróbuj ponownie połączyć się z Microsoft."):
                                win.customApp?(win.english?"Enter the public ID of your Microsoft app approved for Minecraft Java.":"Podaj publiczny identyfikator swojej aplikacji Microsoft zatwierdzonej dla Minecraft Java."):
                                (win.english?"Get a one-time code and enter it on the Microsoft website using your phone or this computer.":"Pobierz jednorazowy kod i wpisz go na stronie Microsoft. Możesz użyć telefonu lub tego komputera.")
                        }
                        QQ.TextField {
                            id:clientId;visible:win.customApp&&win.needsCode&&win.task!=="login";width:parent.width;height:43
                            enabled:!win.busy;maximumLength:36;selectByMouse:true;leftPadding:12
                            color:"white";placeholderText:(win.english?"Microsoft app ID (UUID)":"ID aplikacji Microsoft (UUID)");placeholderTextColor:"#a6a6a6"
                            font.family:"Inter";font.pixelSize:win.width<1000?13:15
                            background:LiquidGlass {radius:12;focused:clientId.activeFocus}
                            onAccepted:if(requestCode.enabled)requestCode.clicked()
                        }
                        Row {
                            spacing:8
                            Action {
                                id:requestCode; text:(win.english?"Sign in":"Zaloguj");iconName:"login";brand:true
                                enabled:win.needsCode&&!win.busy&&(!win.customApp||!!clientId.text.trim())
                                visible:win.needsCode&&win.task!=="login"
                                onClicked:win.page=win.loginPage
                            }
                            Action {
                                text:win.customApp?(win.english?"Use mcauth3":"Użyj mcauth3"):(win.english?"Custom ID":"Własne ID");plain:true;size:14
                                visible:win.needsCode&&win.task!=="login";enabled:!win.busy
                                onClicked:{win.customApp=!win.customApp;win.engineNote="";win.engineError=false}
                            }
                            Action {text:(win.english?"Reconnect":"Połącz ponownie");brand:true;visible:win.remembered&&!win.player;enabled:!win.busy;onClicked:win.call("refresh",[])}
                            Action {text:(win.english?"Sign out":"Wyloguj");iconName:"logout";visible:!!win.player||win.remembered;enabled:!win.busy;onClicked:win.call("logout")}
                        }
                        Rectangle {width:parent.width;height:1;color:"#272727";visible:win.task!=="login"}
                        Label {
                            visible:win.task!=="login"
                            width:parent.width;wrapMode:Text.WordWrap;lineHeight:1.1;color:"#c7c7c7";font.pixelSize:win.small?13:14
                            text:win.remembered?(win.english?"Your session refreshes automatically. Sign out to forget this account.":"Sesja odnawia się automatycznie. Kliknij Wyloguj, aby usunąć zapamiętane konto."):
                                win.player?(win.english?"This account is active for this session only.":"Konto jest aktywne tylko w tej sesji."):
                                (win.customApp?(win.english?"Only use an app you trust.":"Używaj tylko aplikacji, której ufasz."):(win.english?"Sign-in uses the public mcauth3 app registration.":"Logowanie korzysta z publicznej rejestracji mcauth3."))+
                                (win.rememberNext?(win.english?" Microsoft will ask for permission to refresh your session.":" Microsoft poprosi o dostęp do odnawiania sesji."):(win.english?" Your account will not be saved.":" Konto nie zostanie zapisane."))
                        }
                    }
                }
                Label {
                    anchors.bottom:parent.bottom;height:50;width:parent.width;wrapMode:Text.WordWrap;maximumLineCount:2
                    text:win.localize(win.engineNote)
                    color:win.engineError?"#c1c1c1":"#c2c2c2";font.pixelSize:14
                }
            }
            Rectangle {
                anchors.horizontalCenter:parent.horizontalCenter; y:win.page===win.loginPage?10:9
                color:"#f3141414";radius:12;width:Math.min(screen.width-40,toast.implicitWidth+40);height:45
                opacity:win.note!==""?1:0;visible:opacity>0
                Behavior on opacity {NumberAnimation{duration:150}}
                transform:Translate {y:(toast.parent.opacity-1)*10}
                border.color:win.failed?"#b2b2b2":"#636363"
                Label {id:toast;anchors.centerIn:parent;width:Math.min(implicitWidth,screen.width-80);text:win.localize(win.note);color:win.failed?"#c5c5c5":"#f3f3f3";font.pixelSize:14}
            }
            JarDrop {
                id:jarDrop
                anchors.fill:parent;z:10
                profileKey:win.page===4?win.modKey:win.game
                profileName:win.byKey(profileKey).title
                english:win.english
                enabled:win.page!==win.loginPage && !win.busy && !profileDialog.visible &&
                        !home.picker.visible && !!win.byKey(profileKey).geni
                onFilesDropped:(key,files)=>win.importJars(key,files)
                onRejectedFiles:win.feedback("Wybierz lokalny plik JAR do 256 MB.",true)
            }
            MouseArea { anchors.right:parent.right;anchors.bottom:parent.bottom;width:18;height:18;cursorShape:Qt.SizeFDiagCursor;onPressed:win.startSystemResize(Qt.RightEdge|Qt.BottomEdge) }
        }
    }
