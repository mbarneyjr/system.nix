pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking

PopupPanel {
    id: popup

    readonly property var wifiDevice: popup.findWifiDevice()
    readonly property var scannedNetworks: popup.wifiDevice ? popup.sortNetworks(popup.wifiDevice.networks.values) : []
    property var networks: []
    property var pendingNetwork: null
    property var forgetCandidate: null

    Binding {
        target: popup
        property: "networks"
        value: popup.scannedNetworks
        when: popup.pendingNetwork === null
        restoreMode: Binding.RestoreNone
    }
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
        return (network.known ? " " : "") + (popup.requiresNoSecret(network) ? "" : " ") + Math.round(network.signalStrength * 100) + "%";
    }

    function failureText(reason: int): string {
        if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout)
            return "Wrong passphrase";
        if (reason === ConnectionFailReason.WifiNetworkLost)
            return "Network is out of range";
        return "Connection failed";
    }

    function selectNetwork(network: var): void {
        if (network.stateChanging)
            return;
        popup.failure = "";
        popup.forgetCandidate = null;
        popup.pendingNetwork = null;
        if (network.connected) {
            network.disconnect();
        } else if (network.known || popup.requiresNoSecret(network)) {
            popup.attemptedNetwork = network;
            popup.attemptedWasKnown = network.known;
            network.connect();
        } else if (popup.requiresPassphrase(network)) {
            popup.pendingNetwork = network;
        } else {
            popup.failure = "Enterprise networks need nmtui or nmcli";
        }
    }

    function forgetNetwork(network: var): void {
        popup.forgetCandidate = null;
        if (!network.known)
            return;
        if (network.connected)
            network.disconnect();
        network.forget();
    }

    function submitPassphrase(passphrase: string): void {
        if (passphrase.length < 8)
            return;
        popup.failure = "";
        popup.attemptedNetwork = popup.pendingNetwork;
        popup.attemptedWasKnown = popup.pendingNetwork.known;
        popup.pendingNetwork.connectWithPsk(passphrase);
        popup.pendingNetwork = null;
        popup.takeFocus();
    }

    title: "Network"
    toggleVisible: popup.wifiDevice !== null
    toggleOn: Networking.wifiEnabled
    toggleLabel: "Wi-Fi"
    onToggled: Networking.wifiEnabled = !Networking.wifiEnabled

    onVisibleChanged: {
        popup.forgetCandidate = null;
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
                popup.pendingNetwork = network;
        }
    }

    PopupRow {
        visible: popup.wiredConnected()
        active: true
        icon: ""
        label: "Wired"
        detail: "Connected"
    }

    PopupRow {
        visible: Networking.connectivity === NetworkConnectivity.Portal
        icon: ""
        label: "Sign in to this network"
        onClicked: Quickshell.execDetached(["xdg-open", "http://nmcheck.gnome.org/"])
    }

    Label {
        x: Theme.spacing
        width: parent.width - Theme.spacing * 2
        visible: text !== ""
        color: Theme.textDim
        text: popup.status()
    }

    Column {
        width: parent.width
        visible: popup.networks.length > 0 && Networking.wifiEnabled

        Repeater {
            model: popup.networks

            Column {
                id: networkRow

                required property var modelData

                width: parent.width

                PopupRow {
                    active: networkRow.modelData.connected
                    icon: networkRow.modelData.connected ? "" : ""
                    label: networkRow.modelData.name
                    detail: popup.networkDetail(networkRow.modelData)
                    onClicked: popup.selectNetwork(networkRow.modelData)
                    onSecondaryClicked: popup.forgetCandidate = networkRow.modelData.known && popup.forgetCandidate !== networkRow.modelData ? networkRow.modelData : null
                }

                PopupRow {
                    x: Theme.spacing + Theme.iconSize
                    width: parent.width - x
                    visible: popup.forgetCandidate === networkRow.modelData
                    icon: ""
                    label: "Forget this network"
                    onClicked: popup.forgetNetwork(networkRow.modelData)
                }

                Item {
                    x: Theme.spacing + Theme.iconSize
                    width: parent.width - x
                    height: Theme.rowHeight
                    visible: popup.pendingNetwork === networkRow.modelData
                    onVisibleChanged: {
                        if (visible) {
                            passphrase.text = "";
                            passphrase.forceActiveFocus();
                        }
                    }

                    Text {
                        id: passphraseIcon

                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spacing
                        anchors.verticalCenter: parent.verticalCenter
                        width: Theme.iconSize
                        color: Theme.accent
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.largeTextSize
                        text: ""
                    }

                    Label {
                        anchors.left: passphrase.left
                        anchors.verticalCenter: parent.verticalCenter
                        visible: passphrase.text === ""
                        color: Theme.textDim
                        text: popup.failure !== "" ? popup.failure : "Passphrase"
                    }

                    TextInput {
                        id: passphrase

                        anchors.left: passphraseIcon.right
                        anchors.right: parent.right
                        anchors.leftMargin: Theme.spacing
                        anchors.rightMargin: Theme.spacing
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.text
                        font.family: Theme.textFont
                        font.pixelSize: Theme.textSize
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        clip: true

                        Keys.onReturnPressed: popup.submitPassphrase(passphrase.text)
                    }
                }
            }
        }
    }

    Label {
        x: Theme.spacing
        width: parent.width - Theme.spacing * 2
        visible: text !== "" && popup.pendingNetwork === null
        color: Theme.textDim
        text: popup.failure
    }
}
