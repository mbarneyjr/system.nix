pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland

// qmllint disable uncreatable-type
PanelWindow {
    id: osd

    property string mode: ""
    property real storedLevel: 0

    function present(mode: string, level: real): void {
        osd.mode = mode;
        osd.storedLevel = level;
        osd.visible = true;
        hideTimer.restart();
    }

    function nodeLevel(node: var): real {
        if (node === null || node.audio === null || node.audio.muted)
            return 0;
        return node.audio.volume;
    }

    function nodeMuted(node: var): bool {
        return node === null || node.audio === null || node.audio.muted;
    }

    function level(): real {
        if (osd.mode === "volume")
            return osd.nodeLevel(Pipewire.defaultAudioSink);
        if (osd.mode === "microphone")
            return osd.nodeLevel(Pipewire.defaultAudioSource);
        return osd.storedLevel;
    }

    function icon(): string {
        if (osd.mode === "volume")
            return osd.nodeMuted(Pipewire.defaultAudioSink) ? "" : "";
        if (osd.mode === "microphone")
            return osd.nodeMuted(Pipewire.defaultAudioSource) ? "" : "";
        if (osd.mode === "keyboard")
            return "";
        return "";
    }

    visible: false
    color: "transparent"
    implicitWidth: 320
    implicitHeight: Theme.rowHeight + Theme.padding * 2
    exclusionMode: ExclusionMode.Ignore

    anchors.bottom: true
    margins.bottom: Theme.rowHeight * 3

    WlrLayershell.namespace: "quickshell:popup"
    WlrLayershell.layer: WlrLayer.Overlay

    IpcHandler {
        target: "osd"

        function volume(): void {
            osd.present("volume", 0);
        }

        function microphone(): void {
            osd.present("microphone", 0);
        }

        function brightness(percent: int): void {
            osd.present("brightness", percent / 100);
        }

        function keyboard(percent: int): void {
            osd.present("keyboard", percent / 100);
        }
    }

    Timer {
        id: hideTimer

        interval: 1500
        onTriggered: osd.visible = false
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.panelBackground
        border.color: Theme.panelBorder
        border.width: Theme.borderWidth
    }

    Item {
        anchors.fill: parent
        anchors.margins: Theme.padding

        LevelSlider {
            icon: osd.icon()
            value: osd.level()
        }
    }
}
