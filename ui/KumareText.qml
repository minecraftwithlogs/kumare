// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
Text {
    font.family: "Poppins"
    font.kerning: true
    font.hintingPreference: Font.PreferVerticalHinting
    antialiasing: true
    renderType: GraphicsInfo.api===GraphicsInfo.Software ? Text.NativeRendering :
                font.pixelSize>=24 ? Text.CurveRendering : Text.QtRendering
    renderTypeQuality: Text.VeryHighRenderTypeQuality
    font.pixelSize: 15
    font.weight: Font.Medium
    color: "#f9f9f9"
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
