// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick

Column {
    id:panel
    required property var launcher
    spacing:10
    Repeater {
        model:[
            ["pulse",panel.launcher.english?"Play button pulse":"Pulsowanie przycisku gry","radio_button_checked"],
            ["gameSounds",panel.launcher.english?"Minecraft menu sounds":"Dźwięki menu w grze","music_note"],
            ["sound",panel.launcher.english?"Launcher sounds":"Dźwięki launchera","volume_up"]
        ]
        OptionTile {
            required property var modelData
            objectName:modelData[0]
            width:panel.width;height:60
            title:modelData[1];symbol:modelData[2]
            current:String(panel.launcher.effects[modelData[0]])
            choices:["false","true"]
            onChange:choice=>{
                panel.launcher.effects[modelData[0]]=choice==="true"
                panel.launcher.tap()
            }
        }
    }
}
