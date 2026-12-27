import QtQuick
import QtQuick.Controls as QQ

Grid {
    id:grid
    required property var launcher
    columns:3;spacing:14
    Repeater {
        model:6
        QQ.AbstractButton {
            id:tile
            required property int index
            width:(grid.width-2*grid.spacing)/3
            height:(grid.height-grid.spacing)/2
            hoverEnabled:true;focusPolicy:Qt.StrongFocus
            checked:grid.launcher.effects.wallpaper===index
            Accessible.name:(grid.launcher.english?"Wallpaper ":"Tapeta ")+(index+1)
            Accessible.checked:checked
            scale:pressed?.965:hovered?1.02:1
            Behavior on scale {NumberAnimation {duration:220;easing.type:Easing.OutCubic}}
            onClicked:{
                grid.launcher.effects.wallpaper=index
                grid.launcher.effects.sync()
                grid.launcher.tap()
            }
            HoverHandler {cursorShape:Qt.PointingHandCursor}
            background:LiquidGlass {
                radius:16;hot:tile.hovered;focused:tile.visualFocus;emphasized:tile.checked
            }
            contentItem:Item {
                Item {
                    anchors.fill:parent;anchors.margins:7;clip:true
                    Image {
                        anchors.fill:parent
                        source:Qt.resolvedUrl("art/silk/"+tile.index+".webp")
                        sourceSize.width:640;asynchronous:true
                        fillMode:Image.PreserveAspectCrop
                        scale:tile.hovered?1.09:1
                        Behavior on scale {NumberAnimation {duration:420;easing.type:Easing.OutCubic}}
                    }
                    Rectangle {
                        anchors.fill:parent
                        color:Qt.alpha(grid.launcher.accent,grid.launcher.effects.theme===0?0:.14)
                    }
                    Rectangle {
                        anchors.right:parent.right;anchors.top:parent.top;anchors.margins:9
                        width:28;height:28;radius:14;color:grid.launcher.accent
                        scale:tile.checked?1:0
                        Behavior on scale {NumberAnimation {duration:225;easing.type:Easing.OutBack}}
                        Glyph {anchors.centerIn:parent;text:"check";font.pixelSize:19;color:"#101014"}
                    }
                }
            }
        }
    }
}
