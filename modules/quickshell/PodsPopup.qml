pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

PopupPanel {
    id: popup

    readonly property string stateDirectory: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/pods"
    property var status: null
    readonly property bool connected: popup.status !== null && popup.status.connected === true
    readonly property int level: popup.lowestLevel()

    function readStatus(): void {
        try {
            popup.status = JSON.parse(stateFile.text());
        } catch (error) {
            popup.status = null;
        }
    }

    function lowestLevel(): int {
        if (popup.status === null)
            return -1;
        let lowest = -1;
        for (const part of [popup.status.left, popup.status.right, popup.status.headset]) {
            if (part && part.available === true && (lowest < 0 || part.level < lowest))
                lowest = part.level;
        }
        return lowest;
    }

    function partAvailable(part: var): bool {
        return part !== undefined && part !== null && part.available === true;
    }

    function partDetail(part: var): string {
        if (!popup.partAvailable(part))
            return "";
        return (part.in_ear === true ? "In ear  " : "") + (part.charging === true ? " " : "") + part.level + "%";
    }

    function set(key: string, value: string): void {
        Quickshell.execDetached([Quickshell.env("PODS_COMMAND") || "pods", "set", key, value]);
    }

    function stateText(): string {
        if (popup.status === null)
            return "The Pods service is not running";
        if (!popup.connected)
            return "Not connected";
        return "";
    }

    title: popup.status !== null && popup.status.model_name ? popup.status.model_name : "AirPods"

    FileView {
        id: stateFile

        path: popup.stateDirectory + "/status.json"
        watchChanges: true
        onFileChanged: stateFile.reload()
        onLoaded: popup.readStatus()
        onLoadFailed: popup.status = null
    }

    FileView {
        path: popup.stateDirectory
        watchChanges: true
        onFileChanged: stateFile.reload()
    }

    Label {
        x: Theme.spacing
        width: parent.width - Theme.spacing * 2
        visible: text !== ""
        color: Theme.textDim
        text: popup.stateText()
    }

    Column {
        width: parent.width
        visible: popup.status !== null

        PopupRow {
            visible: popup.status !== null && popup.partAvailable(popup.status.left)
            icon: ""
            label: "Left"
            detail: popup.status !== null ? popup.partDetail(popup.status.left) : ""
        }

        PopupRow {
            visible: popup.status !== null && popup.partAvailable(popup.status.right)
            icon: ""
            label: "Right"
            detail: popup.status !== null ? popup.partDetail(popup.status.right) : ""
        }

        PopupRow {
            visible: popup.status !== null && popup.partAvailable(popup.status["case"])
            icon: ""
            label: "Case"
            detail: popup.status !== null ? popup.partDetail(popup.status["case"]) : ""
        }

        PopupRow {
            visible: popup.status !== null && popup.partAvailable(popup.status.headset)
            icon: ""
            label: "Headset"
            detail: popup.status !== null ? popup.partDetail(popup.status.headset) : ""
        }
    }

    Column {
        width: parent.width
        visible: popup.connected && popup.status.supports_noise_control !== false

        PopupRow {
            visible: popup.connected && popup.status.supports_noise_off !== false
            active: popup.connected && popup.status.noise_mode === 0
            label: "Off"
            detail: active ? "" : ""
            onClicked: popup.set("noise", "off")
        }

        PopupRow {
            active: popup.connected && popup.status.noise_mode === 1
            label: "Noise Cancellation"
            detail: active ? "" : ""
            onClicked: popup.set("noise", "anc")
        }

        PopupRow {
            active: popup.connected && popup.status.noise_mode === 2
            label: "Transparency"
            detail: active ? "" : ""
            onClicked: popup.set("noise", "transparency")
        }

        PopupRow {
            visible: popup.connected && popup.status.supports_adaptive === true
            active: popup.connected && popup.status.noise_mode === 3
            label: "Adaptive"
            detail: active ? "" : ""
            onClicked: popup.set("noise", "adaptive")
        }
    }

    Column {
        width: parent.width
        visible: popup.connected

        PopupRow {
            visible: popup.connected && popup.status.supports_conversational_awareness === true
            active: popup.connected && popup.status.conversational_awareness === true
            label: "Conversation Awareness"
            toggle: true
            onClicked: popup.set("conversational_awareness", active ? "false" : "true")
        }

        PopupRow {
            visible: popup.connected && popup.status.supports_one_bud_anc === true
            active: popup.connected && popup.status.one_bud_anc_mode === true
            label: "One-Bud ANC"
            toggle: true
            onClicked: popup.set("one_bud_anc", active ? "false" : "true")
        }
    }
}
