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
    readonly property color base: branded ? glassAccent :
        emphasized ? Qt.tint("#0d0d0d", Qt.alpha(glassAccent,.14)) :
        frosted ? Qt.tint("#101012",Qt.alpha(glassAccent,.025)) : subtle ? "transparent" : "#101010"
    antialiasing: true
    radius: Math.min(14, height*.34)
    color: Qt.tint(base, down ? "#23000000" : hot ? "#11ffffff" : "transparent")
    border.width: focused ? 2 : emphasized || (!subtle && !branded && !denseGlass) ? 1 : 0
    border.color: focused ? (branded ? "#666666" : glassAccent) : emphasized ? Qt.alpha(glassAccent,.35) : "#15ffffff"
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
