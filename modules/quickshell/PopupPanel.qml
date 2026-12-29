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
    implicitHeight: column.implicitHeight + Theme.padding * 2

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
        anchors.margins: Theme.padding
        spacing: Theme.spacing
        focus: true

        Keys.onEscapePressed: panel.visible = false

        Item {
            width: parent.width
            height: Theme.rowHeight

            Label {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.accent
                text: panel.title
            }

            Rectangle {
                id: toggle

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: panel.toggleVisible
                width: Theme.iconSize * 2
                height: Theme.iconSize
                radius: height / 2
                color: panel.toggleOn ? Theme.accent : Theme.panelBorder

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: panel.toggleOn ? parent.width - width - 2 : 2
                    width: parent.height - 4
                    height: parent.height - 4
                    radius: height / 2
                    color: Theme.text
                }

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
            spacing: Theme.spacing
        }
    }
}
