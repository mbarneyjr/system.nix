import QtQuick
import Quickshell

PopupPanel {
    id: popup

    function run(command: list<string>): void {
        popup.visible = false;
        Quickshell.execDetached(command);
    }

    title: "Session"

    Column {
        width: parent.width

        PopupRow {
            icon: "\uf023"
            label: "Lock"
            onClicked: popup.run(["qs", "ipc", "call", "lock", "lock"])
        }

        PopupRow {
            icon: "\uf186"
            label: "Sleep"
            onClicked: popup.run(["systemctl", "suspend"])
        }

        PopupRow {
            icon: "\uf08b"
            label: "Log out"
            onClicked: popup.run(["hyprctl", "dispatch", "hl.dsp.exit()"])
        }

        PopupRow {
            icon: "\uf021"
            label: "Restart"
            onClicked: popup.run(["systemctl", "reboot"])
        }

        PopupRow {
            icon: "\uf011"
            label: "Shut down"
            onClicked: popup.run(["systemctl", "poweroff"])
        }
    }
}
