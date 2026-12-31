// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

Row {
    id:row
    required property int current
    required property int maxGB
    readonly property var choices:[0,2,3,4,6,8,12,16].filter(n=>n<=row.maxGB || n===row.current)
    signal selected(int gb)
    spacing:6
    height:38
    Repeater {
        model:row.choices
        KumareButton {
            required property int modelData
            width:(row.width+row.spacing)/row.choices.length-row.spacing;height:row.height
            brand:row.current===modelData
            plain:!brand
            ink:brand?"#0c1423":hovered||visualFocus?"white":"#b3bfd8"
            onHoveredChanged:if(hovered)row.Window.window.cue(1)
            text:modelData===0?"Auto":modelData+" GB";size:width<55?11:13
            onClicked:{row.Window.window.cue(3);row.selected(modelData)}
        }
    }
}
