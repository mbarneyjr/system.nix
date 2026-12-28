pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

PopupPanel {
    id: popup

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var outputs: popup.filterDevices(Pipewire.nodes.values, true)
    readonly property var inputs: popup.filterDevices(Pipewire.nodes.values, false)

    function filterDevices(values: var, isSink: bool): var {
        const devices = [];
        for (const node of values) {
            if (node.audio && !node.isStream && node.isSink === isSink)
                devices.push(node);
        }
        return devices;
    }

    function deviceName(node: var): string {
        return node.description || node.nickname || node.name;
    }

    function setVolume(node: var, value: real): void {
        node.audio.muted = false;
        node.audio.volume = value;
    }

    title: "Audio"

    PwObjectTracker {
        objects: popup.outputs.concat(popup.inputs)
    }

    Label {
        visible: popup.outputs.length === 0
        color: Theme.textDim
        text: "No output device"
    }

    LevelSlider {
        visible: popup.sink !== null && popup.sink.audio !== null
        icon: visible && popup.sink.audio.muted ? "\uf026" : "\uf028"
        value: visible ? popup.sink.audio.volume : 0
        onMoved: value => popup.setVolume(popup.sink, value)
        onIconClicked: popup.sink.audio.muted = !popup.sink.audio.muted
    }

    Column {
        width: parent.width

        Repeater {
            model: popup.outputs

            PopupRow {
                id: outputRow

                required property var modelData

                active: outputRow.modelData === popup.sink
                icon: outputRow.active ? "\uf00c" : ""
                label: popup.deviceName(outputRow.modelData)
                onClicked: Pipewire.preferredDefaultAudioSink = outputRow.modelData
            }
        }
    }

    Label {
        visible: popup.inputs.length === 0
        color: Theme.textDim
        text: "No input device"
    }

    LevelSlider {
        visible: popup.source !== null && popup.source.audio !== null
        icon: visible && popup.source.audio.muted ? "\uf131" : "\uf130"
        value: visible ? popup.source.audio.volume : 0
        onMoved: value => popup.setVolume(popup.source, value)
        onIconClicked: popup.source.audio.muted = !popup.source.audio.muted
    }

    Column {
        width: parent.width

        Repeater {
            model: popup.inputs

            PopupRow {
                id: inputRow

                required property var modelData

                active: inputRow.modelData === popup.source
                icon: inputRow.active ? "\uf00c" : ""
                label: popup.deviceName(inputRow.modelData)
                onClicked: Pipewire.preferredDefaultAudioSource = inputRow.modelData
            }
        }
    }
}
