pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.UPower

PopupPanel {
    id: popup

    readonly property var battery: UPower.displayDevice

    function formatDuration(seconds: real): string {
        const minutes = Math.round(seconds / 60);
        return Math.floor(minutes / 60) + ":" + String(minutes % 60).padStart(2, "0");
    }

    function batteryStatus(): string {
        if (!popup.battery.isLaptopBattery)
            return "No battery. On external power.";
        const level = Math.round(popup.battery.percentage * 100) + "%";
        if (popup.battery.state === UPowerDeviceState.FullyCharged)
            return level + ", full";
        if (popup.battery.state === UPowerDeviceState.Charging && popup.battery.timeToFull > 0)
            return level + ", " + popup.formatDuration(popup.battery.timeToFull) + " until full";
        if (popup.battery.state === UPowerDeviceState.Charging)
            return level + ", charging";
        if (!UPower.onBattery)
            return level + ", on external power, not charging";
        if (popup.battery.timeToEmpty > 0)
            return level + ", " + popup.formatDuration(popup.battery.timeToEmpty) + " remaining";
        return level + ", on battery";
    }

    function degradationText(): string {
        if (PowerProfiles.degradationReason === PerformanceDegradationReason.LapDetected)
            return "Performance is limited: the computer is on a lap";
        if (PowerProfiles.degradationReason === PerformanceDegradationReason.HighTemperature)
            return "Performance is limited: high temperature";
        return "";
    }

    title: "Power"

    Label {
        x: Theme.spacing
        width: parent.width - Theme.spacing * 2
        wrapMode: Text.WordWrap
        color: Theme.textDim
        text: popup.batteryStatus()
    }

    Column {
        width: parent.width

        PopupRow {
            active: PowerProfiles.profile === PowerProfile.PowerSaver
            icon: ""
            label: "Power saver"
            detail: active ? "" : ""
            onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
        }

        PopupRow {
            active: PowerProfiles.profile === PowerProfile.Balanced
            icon: ""
            label: "Balanced"
            detail: active ? "" : ""
            onClicked: PowerProfiles.profile = PowerProfile.Balanced
        }

        PopupRow {
            visible: PowerProfiles.hasPerformanceProfile
            active: PowerProfiles.profile === PowerProfile.Performance
            icon: ""
            label: "Performance"
            detail: active ? "" : ""
            onClicked: PowerProfiles.profile = PowerProfile.Performance
        }
    }

    Label {
        x: Theme.spacing
        width: parent.width - Theme.spacing * 2
        visible: text !== ""
        wrapMode: Text.WordWrap
        color: Theme.textDim
        text: popup.degradationText()
    }
}
