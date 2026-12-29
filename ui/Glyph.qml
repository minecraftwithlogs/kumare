// SPDX-FileCopyrightText: 2026 kumare contributors
// SPDX-License-Identifier: Zlib
import QtQuick
Text {
    font.family: "Material Symbols Rounded"
    renderType: GraphicsInfo.api===GraphicsInfo.Software ? Text.NativeRendering : Text.CurveRendering
    font.hintingPreference: Font.PreferNoHinting
    font.variableAxes: ({"opsz":24, "wght":450})
    antialiasing: true
    font.pixelSize: 22
    color: "#f8f8f8"
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
