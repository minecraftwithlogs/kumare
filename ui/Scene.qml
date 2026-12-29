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
    scale:.981+.019*opacity
    transform: Translate {y:(1-scene.opacity)*12}
    Behavior on opacity { NumberAnimation { duration:scene.shown?245:100;easing.type:Easing.OutCubic } }
}
