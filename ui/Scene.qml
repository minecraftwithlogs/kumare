// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

Item {
    id: scene
    required property bool shown
    enabled: shown
    opacity: shown?1:0
    visible: shown || opacity>0
    transformOrigin:Item.Center
    readonly property int motion:Window.window?.effects?.motionMode ?? 1
    scale:motion===0?1:.99+.01*opacity
    transform: Translate {y:scene.motion===0?0:(1-scene.opacity)*10}
    Behavior on opacity { NumberAnimation { duration:scene.motion===0?0:scene.motion===2?110:scene.shown?220:90;easing.type:Easing.OutCubic } }
}
