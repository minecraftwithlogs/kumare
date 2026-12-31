import QtQuick

QtObject {
    id: motion
    required property Item target
    property int dx: 0
    property int dy: 0
    property real zoom: 0
    property int lag: 0
    property int span: 270
    property bool hot: false
    property real lift: 0
    property real grow: 0
    property real tilt: 0
    property real shift: 0
    property var watch: null
    property bool ready: false
    readonly property int mode: target?.Window.window?.effects?.motionMode ?? 1
    property real remaining: 0
    property real kick: 0
    property real emphasis: hot && mode ? 1 : 0
    Behavior on emphasis { NumberAnimation { duration: motion.mode===0?0:motion.mode===2?95:175; easing.type:Easing.OutCubic } }
    property Translate slide: Translate {
        x: motion.dx*motion.remaining+motion.shift*motion.emphasis
        y: motion.dy*motion.remaining-motion.lift*motion.emphasis-2*motion.kick
    }
    property Scale resize: Scale {
        origin.x: motion.target.width/2
        origin.y: motion.target.height/2
        xScale: 1-motion.zoom*motion.remaining+motion.grow*motion.emphasis+.035*motion.kick
        yScale: xScale
    }
    property Rotation angle: Rotation {
        origin.x: motion.target.width/2
        origin.y: motion.target.height/2
        angle: motion.tilt*motion.emphasis
    }
    property SequentialAnimation entrance: SequentialAnimation {
        PauseAnimation { duration: motion.mode===2?motion.lag/2:motion.lag }
        NumberAnimation {target:motion; property:"remaining"; to:0; duration:motion.mode===2?motion.span*.55:motion.span; easing.type:Easing.OutCubic}
    }
    property SequentialAnimation response: SequentialAnimation {
        NumberAnimation {target:motion; property:"kick"; to:1; duration:motion.mode===2?45:85; easing.type:Easing.OutQuad}
        NumberAnimation {target:motion; property:"kick"; to:0; duration:motion.mode===2?100:195; easing.type:Easing.OutCubic}
    }
    function enter() {
        entrance.stop()
        remaining=0
        if(ready && mode && target.visible && (dx || dy || zoom)){
            remaining=1
            entrance.start()
        }
    }
    onWatchChanged: if(ready && mode && target.visible) response.restart()
    onModeChanged: if(ready && !mode){entrance.stop();response.stop();remaining=0;kick=0}
    property Connections listener: Connections {
        target: motion.target
        function onVisibleChanged(){motion.enter()}
    }
    Component.onCompleted: {
        target.transform.push(slide);target.transform.push(resize);target.transform.push(angle)
        ready=true
        enter()
    }
}
