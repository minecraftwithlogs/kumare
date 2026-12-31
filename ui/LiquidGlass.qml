// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

Rectangle {
    id:pane
    readonly property color glassAccent: Window.window?.accent || "#eeeeee"
    property bool hot: false
    property bool down: false
    property bool focused: false
    property bool branded: false
    property bool emphasized: false
    property bool denseGlass: false
    property bool frosted:denseGlass
    property bool subtle: false
    readonly property color panelTone:Qt.tint("#101012",Qt.alpha(glassAccent,.092))
    readonly property color base: branded ? glassAccent :
        emphasized ? Qt.tint(panelTone,Qt.alpha(glassAccent,.16)) :
        denseGlass ? Qt.alpha(panelTone,.99) : subtle ? "transparent" : frosted ? Qt.alpha(panelTone,.73) : Qt.alpha(panelTone,.82)
    antialiasing: true
    radius: Math.min(11, height*.26)
    color: Qt.tint(base, down ? "#23000000" : hot ? "#12ffffff" : "transparent")
    border.width:focused?1:0
    border.color: focused ? (branded ? "#666666" : glassAccent) : emphasized ? Qt.alpha(glassAccent,.35) : hot?"#44ffffff":"#18ffffff"
    Loader {
        anchors.fill:parent;active:pane.frosted && pane.denseGlass
        sourceComponent:Frost {corner:pane.radius}
    }
    Rectangle {
        id:flash;antialiasing:true;anchors.fill:parent;radius:pane.radius
        color:pane.branded?"white":pane.glassAccent;opacity:0;visible:opacity>0
        NumberAnimation {id:fade;target:flash;property:"opacity";from:.19;to:0;duration:330;easing.type:Easing.OutCubic}
    }
    onDownChanged:if(down && visible)fade.restart()
    Behavior on border.color {ColorAnimation {duration:150}}
    Behavior on color { ColorAnimation { duration: 110 } }
}
