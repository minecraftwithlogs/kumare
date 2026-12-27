import QtQuick
import QtQuick.Controls as QQ
QQ.AbstractButton {
    id: b
    property string iconName: ""
    readonly property color accent:Window.window?.accent || "#eeeeee"
    property bool brand: false
    property bool plain: false
    property bool active: false
    property string tip: ""
    property int iconSize: 21
    property int size: 15
    property color ink: brand ? "#101010" : "#ebebeb"
    implicitWidth: inner.implicitWidth + (text ? 32 : 16)
    implicitHeight: 40
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: text || tip
    Hint { visible: b.hovered && b.tip!=="" && !b.pressed; text: b.tip }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    opacity: enabled ? 1 : 0.6
    Behavior on ink {ColorAnimation {duration:165}}
    Behavior on opacity {NumberAnimation {duration:165}}
    scale: pressed ? .955 : hovered && enabled ? 1.025 : 1
    transform:Translate {
        y:b.pressed?1:b.hovered && b.enabled?-1.5:0
        Behavior on y {NumberAnimation {duration:190;easing.type:Easing.OutCubic}}
    }
    Behavior on scale { NumberAnimation { duration:b.pressed?95:255; easing.type:Easing.OutCubic } }
    background: LiquidGlass {
        branded:b.brand;emphasized:b.active;hot:b.hovered;down:b.pressed;focused:b.visualFocus
        subtle:b.plain
        opacity:b.plain && !b.active && !b.visualFocus && !b.hovered ? 0 : 1
        Behavior on opacity {NumberAnimation {duration:130}}
    }
    contentItem: Item {
        Row {
            id: inner
            anchors.centerIn: parent
            spacing: 8
            Glyph {
                scale:b.hovered && !b.pressed?1.09:1
                Behavior on scale {NumberAnimation {duration:220;easing.type:Easing.OutCubic}}
                visible: !!b.iconName; text: b.iconName; font.pixelSize: b.iconSize; color: b.ink; anchors.verticalCenter: parent.verticalCenter }
            Label { visible: !!b.text; text: b.text; font.pixelSize: b.size; font.weight: Font.DemiBold; color:b.ink; anchors.verticalCenter:parent.verticalCenter }
        }
    }
}
