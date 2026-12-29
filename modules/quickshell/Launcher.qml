pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// qmllint disable uncreatable-type
PanelWindow {
    id: launcher

    readonly property var commands: [
        {
            icon: "",
            name: "Toggle dark mode",
            command: "if [ \"$(dconf read /org/gnome/desktop/interface/color-scheme)\" = \"'prefer-dark'\" ]; then dconf write /org/gnome/desktop/interface/color-scheme \"'prefer-light'\"; else dconf write /org/gnome/desktop/interface/color-scheme \"'prefer-dark'\"; fi"
        },
        {
            icon: "",
            name: "Power profile: power saver",
            command: "powerprofilesctl set power-saver"
        },
        {
            icon: "",
            name: "Power profile: balanced",
            command: "powerprofilesctl set balanced"
        },
        {
            icon: "",
            name: "Power profile: performance",
            command: "powerprofilesctl set performance"
        },
        {
            icon: "",
            name: "Suspend",
            command: "systemctl suspend"
        },
        {
            icon: "\uf023",
            name: "Lock",
            command: "qs ipc call lock lock"
        },
        {
            icon: "",
            name: "Restart",
            command: "systemctl reboot"
        },
        {
            icon: "",
            name: "Power off",
            command: "systemctl poweroff"
        }
    ]
    property var results: []

    function score(query: string, text: string): real {
        const needle = query.toLowerCase();
        const haystack = text.toLowerCase();
        if (needle.length === 0)
            return 0;
        let total = 0;
        let position = 0;
        let previous = -2;
        for (let index = 0; index < needle.length; index++) {
            const found = haystack.indexOf(needle[index], position);
            if (found < 0)
                return -1;
            total += 1;
            if (found === previous + 1)
                total += 4;
            if (found === 0 || " -_./:".includes(haystack[found - 1]))
                total += 3;
            previous = found;
            position = found + 1;
        }
        return total + 1 / (1 + haystack.length);
    }

    function compare(left: var, right: var): real {
        if (left.score !== right.score)
            return right.score - left.score;
        return left.candidate.name.localeCompare(right.candidate.name);
    }

    function refresh(): void {
        const candidates = [];
        for (const command of launcher.commands)
            candidates.push({
                icon: command.icon,
                name: command.name,
                command: command.command,
                entry: null
            });
        for (const entry of DesktopEntries.applications.values)
            candidates.push({
                icon: "",
                name: entry.name,
                command: "",
                entry: entry
            });

        const scored = [];
        for (const candidate of candidates) {
            const value = launcher.score(input.text, candidate.name);
            if (value >= 0)
                scored.push({
                    score: value,
                    candidate: candidate
                });
        }
        scored.sort(launcher.compare);

        const matches = [];
        for (const item of scored)
            matches.push(item.candidate);
        launcher.results = matches;
        list.currentIndex = 0;
    }

    function activate(candidate: var): void {
        if (candidate.entry)
            candidate.entry.execute();
        else
            Quickshell.execDetached(["sh", "-c", candidate.command]);
        launcher.visible = false;
    }

    visible: false
    color: "transparent"
    implicitWidth: 640
    implicitHeight: Theme.padding * 2 + Theme.rowHeight * 11
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "quickshell:launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    HyprlandFocusGrab {
        id: grab

        windows: [launcher]
        onCleared: launcher.visible = false
    }

    onVisibleChanged: {
        grab.active = launcher.visible;
        if (launcher.visible) {
            input.text = "";
            launcher.refresh();
            input.forceActiveFocus();
        }
    }

    Connections {
        target: DesktopEntries.applications

        function onValuesChanged(): void {
            launcher.refresh();
        }
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            launcher.visible = !launcher.visible;
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.panelBackground
        border.color: Theme.panelBorder
        border.width: Theme.borderWidth
    }

    Text {
        id: prompt

        anchors.left: parent.left
        anchors.leftMargin: Theme.padding
        anchors.verticalCenter: input.verticalCenter
        color: Theme.accent
        font.family: Theme.textFont
        font.pixelSize: Theme.largeTextSize
        text: ">"
    }

    TextInput {
        id: input

        anchors.top: parent.top
        anchors.left: prompt.right
        anchors.right: parent.right
        anchors.topMargin: Theme.padding
        anchors.leftMargin: Theme.spacing
        anchors.rightMargin: Theme.padding
        height: Theme.rowHeight
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        font.family: Theme.textFont
        font.pixelSize: Theme.largeTextSize
        clip: true

        onTextEdited: launcher.refresh()

        Keys.onEscapePressed: launcher.visible = false
        Keys.onDownPressed: list.incrementCurrentIndex()
        Keys.onUpPressed: list.decrementCurrentIndex()
        Keys.onPressed: event => {
            if (event.modifiers === Qt.ControlModifier && event.key === Qt.Key_J) {
                list.incrementCurrentIndex();
                event.accepted = true;
            }
            if (event.modifiers === Qt.ControlModifier && event.key === Qt.Key_K) {
                list.decrementCurrentIndex();
                event.accepted = true;
            }
        }
        Keys.onReturnPressed: {
            if (list.currentIndex >= 0 && list.currentIndex < launcher.results.length)
                launcher.activate(launcher.results[list.currentIndex]);
        }
    }

    ListView {
        id: list

        anchors.top: input.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.topMargin: Theme.padding
        anchors.leftMargin: Theme.borderWidth
        anchors.rightMargin: Theme.borderWidth
        anchors.bottomMargin: Theme.borderWidth
        clip: true
        model: launcher.results

        delegate: Rectangle {
            id: row

            required property var modelData

            width: list.width
            height: Theme.rowHeight
            color: ListView.isCurrentItem ? Theme.selection : "transparent"

            IconImage {
                anchors.left: parent.left
                anchors.leftMargin: Theme.padding
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: Theme.iconSize
                visible: row.modelData.entry !== null
                source: row.modelData.entry ? Quickshell.iconPath(row.modelData.entry.icon, true) : ""
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Theme.padding
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.iconSize
                horizontalAlignment: Text.AlignHCenter
                visible: row.modelData.entry === null
                color: Theme.text
                font.family: Theme.iconFont
                font.pixelSize: Theme.largeTextSize
                text: row.modelData.icon
            }

            Text {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Theme.padding + Theme.iconSize + Theme.spacing
                anchors.rightMargin: Theme.padding
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.textFont
                font.pixelSize: Theme.textSize
                text: row.modelData.name
            }

            MouseArea {
                anchors.fill: parent
                onClicked: launcher.activate(row.modelData)
            }
        }
    }
}
