// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ

Item {
    id: login
    function drop(x,y){if(launcher.animate&&x>backgroundArt.split)ripple.drop(x,y)}
    required property var launcher
    property alias play: primary
    property alias remember: remember
    property alias copyButton: copyButton
    property alias cancel: cancel
    signal signIn()
    signal cancelSignIn()
    readonly property bool signing: launcher.task==="login"
    readonly property bool codeReady: signing && !!launcher.deviceCode
    readonly property bool reconnect: !launcher.addingPremium && launcher.remembered && !launcher.player
    readonly property bool compact: height<665
    readonly property real unit: Math.min(height/716,width/996,1.3)

    property alias backdrop:backgroundArt
    Item {
        id:backgroundArt;anchors.fill:parent
        property real split:Math.round(width*.54)
        ShaderEffect {
            id:ripple;anchors.fill:parent
            property vector2d pointer:Qt.vector2d(0,0)
            property real formIndex:Math.max(0,Math.min(5,login.launcher.effects.wallpaper))
            property real seconds:.75
        property vector4d wave0:Qt.vector4d(0,0,-1,0)
        property vector4d wave1:Qt.vector4d(0,0,-1,0)
        property vector4d wave2:Qt.vector4d(0,0,-1,0)
        property vector4d wave3:Qt.vector4d(0,0,-1,0)
        property vector4d wave4:Qt.vector4d(0,0,-1,0)
        property vector4d wave5:Qt.vector4d(0,0,-1,0)
        function drop(x,y){
            if(motion===0||width<1||height<1)return
            for(let i=0;i<6;i++){
                const name="wave"+i
                if(seconds-this[name].z>=.82){
                    this[name]=Qt.vector4d((x-width*.5)/height,y/height-.5,seconds,1)
                    return
                }
            }
        }
            property color pigment:login.launcher.rawColor
            property vector2d extent:Qt.vector2d(width,height)
            property real radius:launcher.corner
            property real clockAngle:(seconds%16)*Math.PI/8
            property real split:.54
            property real motion:launcher.effects.motionMode===0?0:1
            fragmentShader:"art/ink.qsb"
            FrameAnimation {
                running:login.visible&&login.launcher.animate&&ripple.motion>0&&GraphicsInfo.api!==GraphicsInfo.Software
                onTriggered:ripple.seconds+=Math.min(.05,frameTime)
            }

        }
        Rectangle {
            visible:GraphicsInfo.api===GraphicsInfo.Software||ripple.status===ShaderEffect.Error
            anchors.fill:parent;radius:launcher.corner;color:"#192339"
            Image {x:backgroundArt.split;width:parent.width-x;height:parent.height;source:"art/ink.png";fillMode:Image.PreserveAspectCrop;clip:true}
        }
    }
    MouseArea {
        anchors.fill:parent
        onPressed:mouse=>{
            login.drop(mouse.x,mouse.y)
            launcher.startSystemMove()
        }
    }
    Row {
        id:windowControls
        anchors.right:parent.right;anchors.rightMargin:17; y:13;spacing:2
        KumareButton {plain:true;iconName:"palette";ink:login.launcher.accent;tip:launcher.english?"Themes":"Motywy";onClicked:launcher.openThemes()}
        KumareButton {plain:true;iconName:"remove";tip:(launcher.english?"Minimize":"Minimalizuj");onClicked:launcher.showMinimized()}
        KumareButton {plain:true;iconName:"close";tip:(launcher.english?"Close":"Zamknij");onClicked:Qt.quit()}
    }
    component Field: QQ.AbstractButton {
        id: field
        property bool highlighted:false
        property string symbol
        property string suffix: "chevron_right"
        property color tint: "#c3c3c3"
        width:parent.width;height:Math.round(56*login.unit)
        hoverEnabled:true
        focusPolicy:Qt.StrongFocus
        scale:pressed?0.98:hovered?1.014:1
        Behavior on scale {NumberAnimation {duration:190;easing.type:Easing.OutCubic}}
        Accessible.name:text
        HoverHandler {cursorShape:Qt.PointingHandCursor}
        background:Rectangle {
            radius:13*login.unit;color:field.hovered?Qt.alpha(login.launcher.accent,.18):Qt.alpha(login.launcher.accent,.09)
            border.color:field.visualFocus||field.highlighted?login.launcher.accent:Qt.alpha(login.launcher.accent,.09)
            Behavior on color {ColorAnimation{duration:170}}
        }
        contentItem:Item {
            Glyph {x:18;text:field.symbol;font.pixelSize:21;color:field.tint;anchors.verticalCenter:parent.verticalCenter}
            KumareText {
                x:53;width:parent.width-x-44;anchors.verticalCenter:parent.verticalCenter
                text:field.text
                font.pixelSize:field.highlighted?Math.round(25*login.unit):login.compact?14:15
                font.letterSpacing:field.highlighted?2*login.unit:0
                font.weight:field.highlighted?Font.DemiBold:Font.Medium
                horizontalAlignment:field.highlighted?Text.AlignHCenter:Text.AlignLeft
                color:field.highlighted?login.launcher.accent:"#ebebeb"
            }
            Glyph {anchors.right:parent.right;anchors.rightMargin:16;anchors.verticalCenter:parent.verticalCenter;text:field.suffix;color:field.highlighted?login.launcher.accent:"#a7a7a7";font.pixelSize:20}
        }
    }
    Item {
        width:backgroundArt.split;height:parent.height
        Item {
            id:layout
            width:Math.min(parent.width*0.82,465*login.unit)
            height:Math.round(716*login.unit)
            anchors.centerIn:parent
            Column {
                id:wordmark; property QtObject motionwordmark: KumareMotion { target:wordmark; dx:0; dy:-14; zoom:.045; lag:0;  }
                y:62*login.unit;width:parent.width;spacing:0
                KumareText {width:parent.width;horizontalAlignment:Text.AlignHCenter;text:launcher.english?"EXPAND YOUR BOUNDARIES":"PRZEKRACZAJ GRANICE";font.pixelSize:Math.round(28*login.unit);font.bold:true;color:"#eef3ff";fontSizeMode:Text.Fit}
                KumareText {width:parent.width;horizontalAlignment:Text.AlignHCenter;text:launcher.english?"WITH KUMARE":"Z KUMARE";font.pixelSize:Math.round(28*login.unit);font.bold:true;color:login.launcher.accent}
            }
            Glyph {y:214*login.unit;anchors.horizontalCenter:parent.horizontalCenter;text:"arrow_drop_down";font.pixelSize:26;color:login.launcher.accent}
            Column {
                id:guidance; property QtObject motionguidance: KumareMotion { target:guidance; dx:-14; dy:0; zoom:0; lag:45;  }
                Reveal {target:guidance;delay:50}
                y:160*login.unit;width:parent.width;spacing:4*login.unit
                KumareText {
                    width:parent.width;horizontalAlignment:Text.AlignHCenter;color:"#cdcdcd"
                    font.pixelSize:Math.round(16*login.unit)
                    text:login.codeReady?(launcher.english?"Enter your code at":"Wpisz kod na stronie"):login.signing?(launcher.english?"Connecting to Microsoft…":"Łączenie z Microsoft…"):login.reconnect?(launcher.english?"Reconnect your Microsoft account":"Połącz ponownie konto Microsoft"):(launcher.english?"Use your Microsoft account":"Użyj konta Microsoft")
                }
                KumareText {
                    width:parent.width;horizontalAlignment:Text.AlignHCenter;color:login.launcher.accent
                    font.pixelSize:Math.round(16*login.unit)
                    text:login.codeReady?launcher.verificationUri.replace("https://",""):login.signing?"":(launcher.english?"to launch Minecraft":"i uruchom Minecrafta")
                }
            }
            Item {
                id:form; property QtObject motionform: KumareMotion { target:form; dx:0; dy:14; zoom:.01; lag:65;  }
                Reveal {target:form;delay:110}
                width:Math.min(parent.width,382*login.unit)
                anchors.horizontalCenter:parent.horizontalCenter
                y:274*login.unit;height:260*login.unit
                Field {
                    visible:!login.signing
                    text:launcher.customApp?(launcher.english?"Custom Microsoft app":"Własna aplikacja Microsoft"):(launcher.english?"Microsoft account":"Konto Microsoft")
                    symbol:"person";suffix:"settings"
                    enabled:!launcher.busy
                    onClicked:launcher.page=1
                }
                Field {
                    id:copyButton; property QtObject motioncopyButton: KumareMotion { target:copyButton; dx:0; dy:8; zoom:.04; lag:85;  }
                    highlighted:login.codeReady
                    tint:highlighted?login.launcher.accent:"#c3c3c3"
                    y:(login.signing?0:77)*login.unit
                    height:(login.signing?83:56)*login.unit
                    Behavior on height {NumberAnimation {duration:280;easing.type:Easing.OutCubic}}
                    Behavior on y {NumberAnimation {duration:280;easing.type:Easing.OutCubic}}
                    Behavior on opacity {NumberAnimation {duration:200}}
                    onHighlightedChanged:if(highlighted) codeIn.restart()
                    NumberAnimation {id:codeIn;target:copyButton;property:"scale";from:.96;to:1;duration:310;easing.type:Easing.OutBack}
                    text:login.codeReady?launcher.deviceCode:login.signing?(launcher.english?"Getting a code…":"Pobieranie kodu…"):
                         login.reconnect?(launcher.english?"Remembered account":"Zapamiętane konto"):(launcher.english?"One-time sign-in code":"Jednorazowy kod logowania")
                    symbol:login.reconnect?"verified":"lock"
                    suffix:login.codeReady?(copied.running?"check":"content_copy"):""
                    enabled:login.codeReady
                    opacity:enabled?1:0.72
                    Accessible.name:login.codeReady?(launcher.english?"Copy sign-in code":"Kopiuj kod logowania"):text
                    TextInput {
                        id:clipboard
                        visible:false;readOnly:true
                        text:login.codeReady?launcher.deviceCode:""
                        onTextChanged:copied.stop()
                    }
                    onClicked:{
                        clipboard.selectAll()
                        clipboard.copy()
                        clipboard.deselect()
                        copied.restart()
                    }
                    Timer {id:copied;interval:1600}
                }
                KumareText {
                    visible:login.codeReady
                    id:copyHint
                    Reveal {target:copyHint;distance:5;delay:75}
                    y:94*login.unit;width:parent.width;horizontalAlignment:Text.AlignHCenter
                    font.pixelSize:login.compact?12:14;color:copied.running?login.launcher.accent:"#cdcdcd"
                    text:copied.running?(launcher.english?"Code copied":"Skopiowano kod"):
                         (launcher.english?"Click the code to copy it":"Kliknij kod, aby go skopiować")
                }
                QQ.AbstractButton {
                    id:remember; property QtObject motionremember: KumareMotion { target:remember; dx:-9; dy:0; zoom:0; lag:95; hot:remember.hovered; shift:3 }
                    y:151*login.unit;x:9;width:parent.width-18;height:32*login.unit
                    visible:!login.signing&&!login.reconnect
                    enabled:!launcher.busy;hoverEnabled:true;focusPolicy:Qt.StrongFocus
                    Accessible.role:Accessible.CheckBox;Accessible.name:(launcher.english?"Remember me":"Zapamiętaj mnie")
                    Accessible.checked:launcher.rememberNext
                    onClicked:launcher.rememberNext=!launcher.rememberNext
                    HoverHandler {cursorShape:Qt.PointingHandCursor}
                    contentItem:Row {
                        spacing:11
                        Rectangle {
                            width:21*login.unit;height:width;radius:5;anchors.verticalCenter:parent.verticalCenter
                            color:launcher.rememberNext?login.launcher.accent:"#515158"
                            scale:remember.visualFocus||remember.hovered?1.12:1
                            Behavior on scale {NumberAnimation {duration:220;easing.type:Easing.OutBack}}
                            Behavior on color {ColorAnimation {duration:145}}
                            Glyph {
                                scale:launcher.rememberNext?1:0
                                Behavior on scale {NumberAnimation {duration:220;easing.type:Easing.OutBack}}
                                text:"check";anchors.centerIn:parent;font.pixelSize:17*login.unit;color:"#121212"}
                        }
                        KumareText {text:(launcher.english?"Remember me":"Zapamiętaj mnie");color:"#cdcdcd";font.pixelSize:login.compact?13:14;anchors.verticalCenter:parent.verticalCenter}
                    }
                }
                KumareText {
                    y:(login.signing?128:151)*login.unit;width:parent.width;height:32*login.unit
                    visible:login.signing||login.reconnect
                    color:"#d6d6d6";font.pixelSize:login.compact?12:14;horizontalAlignment:Text.AlignHCenter
                    text:login.codeReady?(launcher.english?"Code expires in ":"Kod ważny przez ")+Math.floor(launcher.remaining/60)+":"+String(launcher.remaining%60).padStart(2,"0"):
                         login.signing||launcher.busy?(launcher.english?"Waiting for Microsoft…":"Czekam na odpowiedź Microsoft…"):(launcher.english?"This device remembers your account":"Konto jest zapamiętane na tym komputerze")
                }
                KumareButton {
                    id:primary;opacity:enabled?1:.84; property QtObject motionprimary: KumareMotion { target:primary; dx:0; dy:11; zoom:.04; lag:115;  }
                    Behavior on y {NumberAnimation {duration:270;easing.type:Easing.OutCubic}}
                    y:(login.signing?178:203)*login.unit;width:parent.width;height:56*login.unit
                    brand:true;ink:"#101a3c";size:Math.round(17*login.unit)
                    enabled:login.signing?login.codeReady:!launcher.busy&&launcher.items.length>0
                    text:login.signing?(launcher.english?"Open Microsoft":"Otwórz Microsoft"):launcher.task==="refresh"?(launcher.english?"Refreshing session…":"Odnawiam sesję…"):
                         login.reconnect?(launcher.english?"Reconnect":"Połącz ponownie"):(launcher.english?"Sign in with Microsoft":"Zaloguj przez Microsoft")
                    iconName:login.signing?"open_in_new":"login"
                    background:Rectangle {
                        radius:14;color:primary.down?Qt.darker(login.launcher.accent,1.08):primary.hovered?Qt.tint(login.launcher.accent,"#55ffffff"):login.launcher.accent
                        border.color:login.launcher.accent
                        Behavior on color {ColorAnimation{duration:180}}
                        Repeater {model:8;Rectangle {required property int index;z:-1;anchors.fill:parent;anchors.margins:-2-index*2;radius:16+index*2;color:Qt.alpha(login.launcher.accent,.038)}}
                    }
                    onClicked:{
                        if (login.signing) Qt.openUrlExternally(launcher.verificationUri)
                        else if (login.reconnect) launcher.call("refresh",[])
                        else login.signIn()
                    }
                }
                KumareText {
                    y:primary.y+primary.height+15*login.unit;width:parent.width;horizontalAlignment:Text.AlignHCenter
                    text:login.signing?(launcher.english?"Keep your code private.":"Nie udostępniaj kodu innym osobom."):login.reconnect?"":launcher.customApp?(launcher.english?"Signing in with your own Microsoft app":"Logowanie przez własną aplikację Microsoft"):(launcher.english?"Device code sign-in via mcauth3":"Logowanie kodem urządzenia przez mcauth3")
                    color:"#c5c5ce";font.pixelSize:login.compact?11:12
                }
            }
        }
        KumareText {
            x:30;anchors.bottom:parent.bottom;anchors.bottomMargin:login.compact?23:30
            text:"© kumare";color:"#afafaf";font.pixelSize:12;font.weight:Font.DemiBold
        }
        KumareButton {
            plain:true;size:13
            x:125;anchors.bottom:parent.bottom;anchors.bottomMargin:login.compact?10:18
            text:launcher.english?"EN":"PL"
            tip:launcher.english?"Polski":"English"
            onClicked:launcher.english=!launcher.english
        }
        KumareButton {
            id:cancel; property QtObject motioncancel: KumareMotion { target:cancel; dx:0; dy:9; zoom:0; lag:135;  }
            anchors.right:parent.right;anchors.rightMargin:16
            anchors.bottom:parent.bottom;anchors.bottomMargin:login.compact?10:18
            plain:true;size:13;ink:"#cfcfcf"
            text:login.signing?(launcher.english?"Cancel":"Anuluj"):(launcher.english?"Open launcher":"Przejdź do launchera")
            iconName:login.signing?"close":"arrow_forward"
            enabled:login.signing?!launcher.cancelling:!launcher.busy
            onClicked:if(login.signing) login.cancelSignIn();else launcher.page=launcher.addingPremium?1:0
        }
    }
}
