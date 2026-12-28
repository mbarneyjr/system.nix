pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking

PopupPanel {
    id: popup

    readonly property var wifiDevice: popup.findWifiDevice()
    readonly property var networks: popup.wifiDevice ? popup.sortNetworks(popup.wifiDevice.networks.values) : []
    property var pendingNetwork: null
    property var attemptedNetwork: null
    property bool attemptedWasKnown: false
    property string failure: ""

    function findWifiDevice(): var {
        for (const device of Networking.devices.values) {
            if (device.type === DeviceType.Wifi)
                return device;
        }
        return null;
    }

    function wiredConnected(): bool {
        for (const device of Networking.devices.values) {
            if (device.connected && device.type === DeviceType.Wired)
                return true;
        }
        return false;
    }

    function compareNetworks(left: var, right: var): real {
        if (left.connected !== right.connected)
            return left.connected ? -1 : 1;
        if (left.known !== right.known)
            return left.known ? -1 : 1;
        const leftBand = Math.round(left.signalStrength * 4);
        const rightBand = Math.round(right.signalStrength * 4);
        if (leftBand !== rightBand)
            return rightBand - leftBand;
        return left.name.localeCompare(right.name);
    }

    function sortNetworks(values: var): var {
        const sorted = [];
        for (const network of values)
            sorted.push(network);
        sorted.sort(popup.compareNetworks);
        return sorted.slice(0, 10);
    }

    function status(): string {
        if (Networking.backend === NetworkBackendType.None)
            return "NetworkManager is not available";
        if (popup.wifiDevice === null)
            return "No Wi-Fi device";
        if (!Networking.wifiHardwareEnabled)
            return "Wi-Fi is off by the hardware switch";
        if (!Networking.wifiEnabled)
            return "Wi-Fi is off";
        if (popup.networks.length === 0)
            return "Scanning...";
        return "";
    }

    function requiresPassphrase(network: var): bool {
        return network.security === WifiSecurityType.WpaPsk || network.security === WifiSecurityType.Sae || network.security === WifiSecurityType.StaticWep || network.security === WifiSecurityType.Unknown;
    }

    function requiresNoSecret(network: var): bool {
        return network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe;
    }

    function networkDetail(network: var): string {
        if (network.state === ConnectionState.Connecting)
            return "Connecting...";
        if (network.state === ConnectionState.Disconnecting)
            return "Disconnecting...";
        return (network.known ? "\uf0c7 " : "") + (popup.requiresNoSecret(network) ? "" : "\uf023 ") + Math.round(network.signalStrength * 100) + "%";
    }

    function failureText(reason: int): string {
        if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout)
            return "Wrong passphrase";
        if (reason === ConnectionFailReason.WifiNetworkLost)
            return "Network is out of range";
        return "Connection failed";
    }

    function promptPassphrase(network: var): void {
        popup.pendingNetwork = network;
        passphrase.text = "";
        passphrase.forceActiveFocus();
    }

    function selectNetwork(network: var): void {
        if (network.stateChanging)
            return;
        popup.failure = "";
        popup.pendingNetwork = null;
        if (network.connected) {
            network.disconnect();
        } else if (network.known || popup.requiresNoSecret(network)) {
            popup.attemptedNetwork = network;
            popup.attemptedWasKnown = network.known;
            network.connect();
        } else if (popup.requiresPassphrase(network)) {
            popup.promptPassphrase(network);
        } else {
            popup.failure = "Enterprise networks need nmtui or nmcli";
        }
    }

    function forgetNetwork(network: var): void {
        if (!network.known)
            return;
        if (network.connected)
            network.disconnect();
        network.forget();
    }

    function submitPassphrase(): void {
        if (passphrase.text.length < 8)
            return;
        popup.failure = "";
        popup.attemptedNetwork = popup.pendingNetwork;
        popup.attemptedWasKnown = popup.pendingNetwork.known;
        popup.pendingNetwork.connectWithPsk(passphrase.text);
        popup.pendingNetwork = null;
        passphrase.text = "";
        popup.takeFocus();
    }

    title: "Network"
    action: popup.wifiDevice === null ? "" : Networking.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off"
    onActionClicked: Networking.wifiEnabled = !Networking.wifiEnabled

    onVisibleChanged: {
        popup.pendingNetwork = null;
        popup.failure = "";
        if (popup.wifiDevice)
            popup.wifiDevice.scannerEnabled = popup.visible;
    }

    Connections {
        target: popup.attemptedNetwork

        function onConnectionFailed(reason: int): void {
            const network = popup.attemptedNetwork;
            popup.failure = popup.failureText(reason);
            if (!popup.attemptedWasKnown)
                network.forget();
            if (reason !== ConnectionFailReason.WifiNetworkLost && popup.requiresPassphrase(network))
                popup.promptPassphrase(network);
        }
    }

    PopupRow {
        visible: popup.wiredConnected()
        active: true
        icon: "\uf0e8"
        label: "Wired"
        detail: "Connected"
    }

    PopupRow {
        visible: Networking.connectivity === NetworkConnectivity.Portal
        icon: "\uf090"
        label: "Sign in to this network"
        onClicked: Quickshell.execDetached(["xdg-open", "http://nmcheck.gnome.org/"])
    }

    Label {
        visible: text !== ""
        color: Theme.textDim
        text: popup.status()
    }

    Column {
        width: parent.width
        visible: popup.networks.length > 0 && Networking.wifiEnabled

        Repeater {
            model: popup.networks

            PopupRow {
                id: networkRow

                required property var modelData

                active: networkRow.modelData.connected
                icon: "\uf1eb"
                label: networkRow.modelData.name
                detail: popup.networkDetail(networkRow.modelData)
                onClicked: popup.selectNetwork(networkRow.modelData)
                onSecondaryClicked: popup.forgetNetwork(networkRow.modelData)
            }
        }
    }

    Label {
        visible: text !== ""
        color: Theme.textDim
        text: popup.failure
    }

    Item {
        width: parent.width
        height: Theme.rowHeight
        visible: popup.pendingNetwork !== null

        Label {
            id: passphraseLabel

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.accent
            text: popup.pendingNetwork ? "Passphrase for " + popup.pendingNetwork.name + ":" : ""
        }

        TextInput {
            id: passphrase

            anchors.left: passphraseLabel.right
            anchors.right: parent.right
            anchors.leftMargin: Theme.spacing
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.text
            font.family: Theme.textFont
            font.pixelSize: Theme.textSize
            echoMode: TextInput.NoEcho
            clip: true

            Keys.onReturnPressed: popup.submitPassphrase()
        }
    }
}
