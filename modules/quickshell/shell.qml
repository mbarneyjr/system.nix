//@ pragma UseQApplication
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    id: root

    function wiredConnected(): bool {
        for (const device of Networking.devices.values) {
            if (device.connected && device.type === DeviceType.Wired)
                return true;
        }
        return false;
    }

    function networkIcon(): string {
        if (root.wiredConnected())
            return "";
        for (const device of Networking.devices.values) {
            if (device.connected)
                return "";
        }
        return "";
    }

    function powerIcon(): string {
        if (!UPower.onBattery)
            return "";
        if (UPower.displayDevice.percentage > 0.8)
            return "";
        if (UPower.displayDevice.percentage > 0.2)
            return "";
        return "";
    }

    function volumeIcon(): string {
        if (Pipewire.defaultAudioSink.audio.muted)
            return "";
        if (Pipewire.defaultAudioSink.audio.volume < 0.5)
            return "";
        return "";
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    Connections {
        target: UPower

        function onOnBatteryChanged(): void {
            PowerProfiles.profile = UPower.onBattery ? PowerProfile.PowerSaver : PowerProfile.Balanced;
        }
    }

    Launcher {}

    LockScreen {}

    Osd {}

    function togglePopup(popup: var): void {
        const show = !popup.visible;
        networkPopup.visible = false;
        bluetoothPopup.visible = false;
        audioPopup.visible = false;
        powerPopup.visible = false;
        sessionPopup.visible = false;
        podsPopup.visible = false;
        trayMenuPopup.visible = false;
        popup.visible = show;
    }

    TrayMenuPopup {
        id: trayMenuPopup

        barWindows: bars.instances
    }

    NetworkPopup {
        id: networkPopup

        barWindows: bars.instances
    }

    BluetoothPopup {
        id: bluetoothPopup

        barWindows: bars.instances
    }

    AudioPopup {
        id: audioPopup

        barWindows: bars.instances
    }

    PowerPopup {
        id: powerPopup

        barWindows: bars.instances
    }

    SessionPopup {
        id: sessionPopup

        barWindows: bars.instances
    }

    PodsPopup {
        id: podsPopup

        barWindows: bars.instances
    }

    Variants {
        id: bars

        model: Quickshell.screens

        // qmllint disable uncreatable-type
        PanelWindow {
            id: bar

            required property var modelData
            screen: modelData
            property var monitor: Hyprland.monitorFor(modelData)

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: Theme.barHeight
            color: "transparent"

            WlrLayershell.namespace: "quickshell:bar"

            Rectangle {
                anchors.fill: parent
                color: Theme.barBackground
            }

            RowLayout {
                anchors.left: parent.left
                anchors.leftMargin: Theme.spacing
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacing

                Repeater {
                    model: Hyprland.workspaces

                    Rectangle {
                        id: ws

                        required property var modelData
                        visible: modelData.monitor === bar.monitor
                        implicitWidth: 22
                        implicitHeight: 22
                        color: modelData.focused ? Theme.selection : "transparent"
                        border.color: Theme.text
                        border.width: modelData.active && !modelData.focused ? 1 : 0

                        Text {
                            anchors.centerIn: parent
                            text: ws.modelData.name
                            color: Theme.text
                            font.family: Theme.textFont
                            font.pixelSize: Theme.textSize
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: ws.modelData.activate()
                        }
                    }
                }
            }

            RowLayout {
                anchors.right: clockText.left
                anchors.rightMargin: Theme.padding
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.padding

                Repeater {
                    model: SystemTray.items

                    IconImage {
                        id: trayItem

                        required property var modelData
                        source: modelData.icon
                        implicitSize: 18

                        QsMenuOpener {
                            id: trayMenu

                            menu: trayItem.modelData.menu
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton || trayItem.modelData.onlyMenu) {
                                    if (trayItem.modelData.hasMenu) {
                                        trayMenuPopup.item = trayItem.modelData;
                                        root.togglePopup(trayMenuPopup);
                                    }
                                } else if (trayMenu.children.values.length > 0) {
                                    trayMenu.children.values[0].triggered();
                                } else {
                                    trayItem.modelData.activate();
                                }
                            }
                        }
                    }
                }

                StatusItem {
                    visible: podsPopup.connected
                    icon: ""
                    label: podsPopup.level >= 0 ? podsPopup.level + "%" : ""
                    onClicked: root.togglePopup(podsPopup)
                }

                StatusItem {
                    visible: Bluetooth.defaultAdapter !== null
                    opacity: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled ? 1 : 0.4
                    icon: ""
                    onClicked: root.togglePopup(bluetoothPopup)
                }

                StatusItem {
                    icon: root.networkIcon()
                    onClicked: root.togglePopup(networkPopup)
                }

                StatusItem {
                    visible: Pipewire.defaultAudioSink !== null && Pipewire.defaultAudioSink.audio !== null
                    icon: visible ? root.volumeIcon() : ""
                    onClicked: root.togglePopup(audioPopup)
                    onScrolled: delta => Pipewire.defaultAudioSink.audio.volume = Math.max(0, Math.min(1, Pipewire.defaultAudioSink.audio.volume + (delta > 0 ? 0.05 : -0.05)))
                }

                StatusItem {
                    icon: root.powerIcon()
                    label: UPower.displayDevice.isLaptopBattery ? Math.round(UPower.displayDevice.percentage * 100) + "%" : ""
                    onClicked: root.togglePopup(powerPopup)
                }

                StatusItem {
                    icon: "\uf011"
                    onClicked: root.togglePopup(sessionPopup)
                }
            }

            Text {
                id: clockText

                anchors.right: parent.right
                anchors.rightMargin: Theme.spacing
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.text
                font.family: Theme.textFont
                font.pixelSize: Theme.textSize
                text: Qt.formatDateTime(clock.date, "ddd MMM dd hh:mm:ss AP")
            }

            SystemClock {
                id: clock
                precision: SystemClock.Seconds
            }
        }
    }
}
