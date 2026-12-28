pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property bool dark: Qt.styleHints.colorScheme !== Qt.ColorScheme.Light

    readonly property color text: dark ? "white" : "black"
    readonly property color textDim: dark ? Qt.rgba(1, 1, 1, 0.6) : Qt.rgba(0, 0, 0, 0.6)
    readonly property color accent: dark ? "#4cb9b9" : "#1f7a7a"
    readonly property color selection: dark ? "#554cb9b9" : "#551f7a7a"
    readonly property color barBackground: dark ? Qt.rgba(0, 0, 0, 0.33) : Qt.rgba(1, 1, 1, 0.5)
    readonly property color panelBackground: dark ? Qt.rgba(0, 0, 0, 0.66) : Qt.rgba(1, 1, 1, 0.8)
    readonly property color panelBorder: dark ? Qt.rgba(1, 1, 1, 0.33) : Qt.rgba(0, 0, 0, 0.33)

    readonly property string textFont: Qt.fontFamilies().includes("Berkeley Mono") ? "Berkeley Mono" : "IoskeleyMono Nerd Font Mono"
    readonly property string iconFont: "Symbols Nerd Font"

    readonly property int textSize: 16
    readonly property int largeTextSize: 18
    readonly property int barIconSize: 16

    readonly property int barHeight: 32
    readonly property int rowHeight: 32
    readonly property int iconSize: 20
    readonly property int spacing: 8
    readonly property int padding: 12
    readonly property int borderWidth: 1
}
