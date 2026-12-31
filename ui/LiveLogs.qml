// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
import QtQuick.Controls as QQ


Item {
    id:panel
    required property var launcher
    readonly property bool en:launcher.english
    property string status:"loading"
    property bool following:true
    property bool problemsOnly:false
    property var history:[]
    property int serial:0
    readonly property string query:search.text.trim().toLowerCase()
    readonly property int count:lines.count
    readonly property int capacity:800

    Component.onCompleted: reader.start(launcher.game)
    Component.onDestruction: reader.stop()
    Connections {
        target: reader
        function onLine(data) {
            try {panel.receive(JSON.parse(data))}
            catch(e) {panel.status="error"}
        }
        function onExited(code) {if(code!==0) panel.status="error"}
    }
    ListModel {id:lines}
    function include(row) {
        return (!problemsOnly || row.problem) && (!query || row.message.toLowerCase().includes(query))
    }
    function receive(event) {
        if (event.reset) {
            history=[]
            serial=0
            lines.clear()
        }
        status=event.state
        for (const message of event.lines) {
            const row={number:++serial,message:message,problem:/\b(WARN|WARNING|ERROR|FATAL)\b|Exception|Caused by:/i.test(message)}
            history.push(row)
            if (include(row)) lines.append(row)
        }
        if(history.length>capacity) history.splice(0,history.length-capacity)
        while(lines.count && lines.get(0).number<=serial-capacity) lines.remove(0)
        if(following) Qt.callLater(scrollDown)
    }
    function scrollDown() {
        if (following && lines.count) view.positionViewAtEnd()
    }
    function filterRows() {
        lines.clear()
        for (const row of history) if (include(row)) lines.append(row)
        if (following) Qt.callLater(scrollDown)
    }
    onQueryChanged:filterRows()
    onProblemsOnlyChanged:filterRows()
    onFollowingChanged:if(following) Qt.callLater(scrollDown)
    function copyVisible() {
        const selected=[]
        for(let i=0;i<lines.count;i++) selected.push(lines.get(i).message)
        clipboard.text=selected.join("\n")
        clipboard.selectAll()
        clipboard.copy()
        clipboard.text=""
        copied.restart()
    }
    TextEdit {id:clipboard;visible:false;readOnly:true;textFormat:TextEdit.PlainText}
    Timer {id:copied;interval:1400}
    KumareText {text:panel.en?"Live logs":"Logi na żywo";font.pixelSize:33;font.weight:Font.Bold;font.letterSpacing:-1}
    Row {
        id:tools; property QtObject motiontools: KumareMotion { target:tools; dx:9; dy:0; zoom:0; lag:0;  };anchors.right:parent.right;spacing:8
        KumareButton {
            iconName:panel.following?"pause":"play_arrow"
            text:panel.following?(panel.en?"Pause":"Pauza"):(panel.en?"Follow":"Śledź")
            tip:panel.en?"Toggle auto-scroll":"Włącz lub wyłącz przewijanie"
            size:14;brand:!panel.following;onClicked:panel.following=!panel.following
        }
        KumareButton {
            iconName:copied.running?"check":"content_copy"
            tip:panel.en?"Copy filtered log":"Kopiuj widoczne wpisy";enabled:lines.count>0
            onClicked:panel.copyVisible()
        }
        KumareButton {
            iconName:"folder_open";tip:panel.en?"Open logs folder":"Otwórz folder logów"
            enabled:panel.status==="ready" && !!launcher.folderUrl
            onClicked:Qt.openUrlExternally(launcher.folderUrl+"/logs")
        }
    }
    KumareText {
        y:44;width:parent.width
        text:launcher.picked.title+"   ·   "+launcher.version+"   /   logs/latest.log"
        font.pixelSize:13;color:"#adadad"
    }
    SearchBox {
        id:search; property QtObject motionsearch: KumareMotion { target:search; dx:-12; dy:0; zoom:0; lag:30;  };y:83;width:filter.x-12;english:panel.en
        placeholderText:panel.en?"Search logs":"Szukaj w logach"
    }
    KumareButton {
        id:filter; property QtObject motionfilter: KumareMotion { target:filter; dx:10; dy:0; zoom:0; lag:40;  };y:84;anchors.right:parent.right;size:13
        text:panel.en?"Warnings and errors":"Ostrzeżenia i błędy"
        iconName:panel.problemsOnly?"check":"filter_list";brand:panel.problemsOnly
        onClicked:panel.problemsOnly=!panel.problemsOnly
    }
    LiquidGlass {
        id:consoleBox; property QtObject motionconsoleBox: KumareMotion { target:consoleBox; dx:0; dy:12; zoom:.012; lag:65;  }
        y:141;width:parent.width;height:parent.height-y-36
        color:Qt.alpha(Qt.tint("#0b0b0e",Qt.alpha(Window.window?.accent || "white",0.036)),0.76);radius:17
        ListView {
            id:view
            anchors.fill:parent;anchors.margins:12;clip:true
            model:lines;boundsBehavior:Flickable.StopAtBounds
            onMovementStarted:if(!atYEnd||verticalVelocity<0) panel.following=false
            onContentYChanged:if(moving && !atYEnd) panel.following=false
            QQ.ScrollBar.vertical:QQ.ScrollBar {onPressedChanged:if(pressed) panel.following=false}
            delegate:Rectangle {
                id:entry
                required property int number
                required property string message
                required property bool problem
                width:view.width-10;height:Math.max(25,body.implicitHeight+8)
                color:problem?"#1a1414":"transparent";radius:6
                KumareText {
                    x:2;y:4;width:43;horizontalAlignment:Text.AlignRight
                    font.family:"monospace";font.pixelSize:12;color:"#858585";text:entry.number
                }
                TextEdit {
                    id:body
                    x:56;y:4;width:parent.width-x-5
                    text:entry.message;font.family:"monospace";font.pixelSize:13
                    color:entry.problem?"white":"#cccccc";font.bold:entry.problem
                    readOnly:true;selectByMouse:true;textFormat:TextEdit.PlainText
                    wrapMode:TextEdit.WrapAtWordBoundaryOrAnywhere
                }
            }
        }
        KumareText {
            visible:!lines.count;anchors.centerIn:parent;font.pixelSize:14;color:"#bcbcbc"
            text:panel.status==="error"?(panel.en?"Cannot read latest.log":"Nie można odczytać latest.log"):
                 panel.history.length?(panel.en?"No matching lines":"Brak pasujących wpisów"):
                 panel.en?"Waiting for Minecraft to write logs…":"Czekam na pierwsze wpisy Minecrafta…"
        }
    }
    Row {
        spacing:9;anchors.bottom:parent.bottom;height:26
        Rectangle {width:7;height:7;radius:4;anchors.verticalCenter:parent.verticalCenter;color:panel.status==="ready"&&panel.following?"white":"#777777"}
        KumareText {
            anchors.verticalCenter:parent.verticalCenter;font.pixelSize:12;color:"#bcbcbc"
            text:panel.status==="error"?(panel.en?"Read error":"Błąd odczytu"):
                 panel.status!=="ready"?(panel.en?"Waiting for file":"Oczekiwanie na plik"):
                 panel.following?(panel.en?"Auto-scroll":"Autoprzewijanie"):(panel.en?"Scroll paused":"Przewijanie wstrzymane")
        }
    }
    KumareText {
        anchors.right:parent.right;anchors.bottom:parent.bottom;height:26;font.pixelSize:12;color:"#acacac"
        text:(panel.en?"Lines shown  ":"Widoczne wpisy  ")+lines.count+" / "+Math.min(panel.serial,panel.capacity)
    }
}
