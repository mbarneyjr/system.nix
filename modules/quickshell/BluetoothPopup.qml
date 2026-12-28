pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth

PopupPanel {
    id: popup

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: popup.adapter ? popup.sortDevices(popup.adapter.devices.values) : []
    property var pairingDevice: null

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
            return "\uf025";
        if (device.icon.includes("keyboard"))
            return "\uf11c";
        if (device.icon.includes("mouse"))
            return "\uf245";
        if (device.icon.includes("phone"))
            return "\uf10b";
        if (device.icon.includes("computer"))
            return "\uf109";
        return "\uf294";
    }

    function deviceDetail(device: var): string {
        if (device.pairing)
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
            return "\uf0c7";
        return "";
    }

    function selectDevice(device: var): void {
        if (device.pairing || device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting)
            return;
        if (device.connected) {
            device.disconnect();
        } else if (device.paired) {
            device.connect();
        } else {
            popup.pairingDevice = device;
            device.pair();
        }
    }

    function forgetDevice(device: var): void {
        if (device.pairing)
            device.cancelPair();
        else if (device.paired)
            device.forget();
    }

    title: "Bluetooth"
    action: popup.adapter === null ? "" : popup.adapter.enabled ? "On" : "Off"
    onActionClicked: popup.adapter.enabled = !popup.adapter.enabled

    Binding {
        target: popup.adapter
        property: "discovering"
        value: popup.visible && popup.adapter !== null && popup.adapter.enabled
        when: popup.adapter !== null
    }

    Connections {
        target: popup.pairingDevice

        function onPairedChanged(): void {
            const device = popup.pairingDevice;
            if (!device.paired)
                return;
            popup.pairingDevice = null;
            device.trusted = true;
            device.connect();
        }
    }

    Label {
        visible: text !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        color: Theme.textDim
        text: popup.status()
    }

    Column {
        width: parent.width
        visible: popup.devices.length > 0 && popup.adapter !== null && popup.adapter.enabled

        Repeater {
            model: popup.devices

            PopupRow {
                id: deviceRow

                required property var modelData

                active: deviceRow.modelData.connected
                icon: popup.deviceIcon(deviceRow.modelData)
                label: deviceRow.modelData.name
                detail: popup.deviceDetail(deviceRow.modelData)
                onClicked: popup.selectDevice(deviceRow.modelData)
                onSecondaryClicked: popup.forgetDevice(deviceRow.modelData)
            }
        }
    }
}
