pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

PopupPanel {
    id: popup

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: popup.adapter ? popup.sortDevices(popup.adapter.devices.values) : []
    property var pairingDevice: null
    property var forgetCandidate: null
    property string pairFailure: ""

    property bool lowEnergy: true
    readonly property list<string> lowEnergyCommand: ["/run/wrappers/bin/sudo", "-n", "/run/current-system/sw/bin/bluetooth-low-energy"]

    onVisibleChanged: {
        popup.forgetCandidate = null;
        if (popup.visible)
            lowEnergyStatus.running = true;
    }

    Process {
        id: lowEnergyStatus

        command: popup.lowEnergyCommand.concat(["status"])
        stdout: StdioCollector {
            onStreamFinished: popup.lowEnergy = text.trim() !== "off"
        }
    }

    Process {
        id: lowEnergyChange

        command: popup.lowEnergyCommand.concat([popup.lowEnergy ? "off" : "on"])
        onExited: lowEnergyStatus.running = true
    }

    function compareDevices(left: var, right: var): real {
        if (left.connected !== right.connected)
            return left.connected ? -1 : 1;
        if (left.paired !== right.paired)
            return left.paired ? -1 : 1;
        return left.name.localeCompare(right.name);
    }

    function sortDevices(values: var): var {
        const sorted = [];
        for (const device of values) {
            if (device.blocked)
                continue;
            if (device.deviceName === "" && !device.paired)
                continue;
            sorted.push(device);
        }
        sorted.sort(popup.compareDevices);
        return sorted.slice(0, 10);
    }

    function status(): string {
        if (popup.adapter === null)
            return "No Bluetooth adapter";
        if (popup.adapter.state === BluetoothAdapterState.Blocked)
            return "Bluetooth is blocked. Run: rfkill unblock bluetooth";
        if (!popup.adapter.enabled)
            return "Bluetooth is off";
        if (popup.devices.length === 0)
            return "Scanning...";
        return "";
    }

    function deviceIcon(device: var): string {
        if (device.icon.includes("headset") || device.icon.includes("headphone") || device.icon.includes("audio"))
            return "";
        if (device.icon.includes("keyboard"))
            return "";
        if (device.icon.includes("mouse"))
            return "";
        if (device.icon.includes("phone"))
            return "";
        if (device.icon.includes("computer"))
            return "";
        return "";
    }

    function deviceDetail(device: var): string {
        if (device.pairing || popup.pairingDevice === device)
            return "Pairing...";
        if (device.state === BluetoothDeviceState.Connecting)
            return "Connecting...";
        if (device.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting...";
        if (device.connected && device.batteryAvailable)
            return Math.round(device.battery * 100) + "%";
        if (device.connected)
            return "Connected";
        if (device.paired)
            return "";
        return "";
    }

    function selectDevice(device: var): void {
        popup.forgetCandidate = null;
        if (pairProcess.running || device.pairing || device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting)
            return;
        if (device.connected) {
            device.disconnect();
        } else if (device.paired) {
            device.connect();
        } else {
            popup.pairingDevice = device;
            popup.pairFailure = "";
            pairProcess.command = ["/bin/sh", "-c", "b=/run/current-system/sw/bin/bluetoothctl; $b pairable on; $b --agent NoInputNoOutput --timeout 30 pair \"$1\" && $b trust \"$1\" && $b connect \"$1\"", "pair", device.address];
            pairProcess.running = true;
        }
    }

    function requestForget(device: var): void {
        if (device.pairing)
            device.cancelPair();
        else if ((device.paired || device.trusted || device.connected) && popup.forgetCandidate !== device)
            popup.forgetCandidate = device;
        else
            popup.forgetCandidate = null;
    }

    function forgetDevice(device: var): void {
        popup.forgetCandidate = null;
        device.forget();
    }

    title: "Bluetooth"
    toggleVisible: popup.adapter !== null
    toggleOn: popup.adapter !== null && popup.adapter.enabled
    onToggled: popup.adapter.enabled = !popup.adapter.enabled

    Binding {
        target: popup.adapter
        property: "discovering"
        value: popup.visible && popup.adapter !== null && popup.adapter.enabled
        when: popup.adapter !== null
    }

    Process {
        id: pairProcess

        onExited: exitCode => {
            popup.pairingDevice = null;
            if (exitCode !== 0)
                popup.pairFailure = "Pair failed. Put the device in pair mode, then click it again.";
        }
    }

    Label {
        x: Theme.spacing
        width: parent.width - Theme.spacing * 2
        visible: text !== ""
        wrapMode: Text.WordWrap
        color: Theme.textDim
        text: popup.pairFailure
    }

    Label {
        x: Theme.spacing
        width: parent.width - Theme.spacing * 2
        visible: text !== ""
        wrapMode: Text.WordWrap
        color: Theme.textDim
        text: popup.status()
    }

    Column {
        width: parent.width
        visible: popup.devices.length > 0 && popup.adapter !== null && popup.adapter.enabled

        Repeater {
            model: popup.devices

            Column {
                id: deviceRow

                required property var modelData

                width: parent.width

                PopupRow {
                    active: deviceRow.modelData.connected
                    icon: popup.deviceIcon(deviceRow.modelData)
                    label: deviceRow.modelData.name
                    detail: popup.deviceDetail(deviceRow.modelData)
                    onClicked: popup.selectDevice(deviceRow.modelData)
                    onSecondaryClicked: popup.requestForget(deviceRow.modelData)
                }

                PopupRow {
                    x: Theme.spacing + Theme.iconSize
                    width: parent.width - x
                    visible: popup.forgetCandidate === deviceRow.modelData
                    icon: ""
                    label: "Forget this device"
                    onClicked: popup.forgetDevice(deviceRow.modelData)
                }
            }
        }
    }

    PopupRow {
        visible: popup.adapter !== null
        active: popup.lowEnergy
        label: "Low energy"
        toggle: true
        onClicked: lowEnergyChange.running = true
    }
}
