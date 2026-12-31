pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// qmllint disable uncreatable-type
PanelWindow {
    id: panel

    required property string title
    property bool toggleVisible: false
    property bool toggleOn: false
    property string toggleLabel: ""
    property var barWindows: []
    default property alias content: body.data

    signal toggled

    function takeFocus(): void {
        column.forceActiveFocus();
    }

    visible: false
    color: "transparent"
    implicitWidth: 380
    implicitHeight: column.implicitHeight + Theme.spacing

    anchors {
        top: true
        right: true
    }

    WlrLayershell.namespace: "quickshell:popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    onVisibleChanged: {
        grab.active = panel.visible;
        if (panel.visible)
            panel.takeFocus();
    }

    HyprlandFocusGrab {
        id: grab

        windows: [panel].concat(panel.barWindows)
        onCleared: panel.visible = false
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.panelBackground
        border.color: Theme.panelBorder
        border.width: Theme.borderWidth
    }

    Column {
        id: column

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing / 2
        spacing: Theme.spacing / 2
        focus: true

        Keys.onEscapePressed: panel.visible = false

        Item {
            width: parent.width
            height: Theme.rowHeight

            Label {
                anchors.left: parent.left
                anchors.leftMargin: Theme.spacing
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.accent
                text: panel.title
            }

            ToggleSwitch {
                id: toggle

                anchors.right: parent.right
                anchors.rightMargin: Theme.spacing
                anchors.verticalCenter: parent.verticalCenter
                visible: panel.toggleVisible
                on: panel.toggleOn

                MouseArea {
                    anchors.fill: parent
                    onClicked: panel.toggled()
                }
            }

            Label {
                anchors.right: toggle.left
                anchors.rightMargin: Theme.spacing
                anchors.verticalCenter: parent.verticalCenter
                visible: panel.toggleVisible
                color: Theme.textDim
                text: panel.toggleLabel
            }
        }

        Column {
            id: body

            width: parent.width
            spacing: Theme.spacing / 2
        }
    }
}
