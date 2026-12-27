import QtQuick

Item {
    id: scene
    required property bool shown
    enabled: shown
    opacity: shown?1:0
    visible: shown || opacity>0
    transformOrigin:Item.Center
    scale:.981+.019*opacity
    transform: Translate {y:(1-scene.opacity)*(scene.shown?15:-6)}
    Behavior on opacity { NumberAnimation { duration:scene.shown?310:105;easing.type:Easing.OutCubic } }
}
