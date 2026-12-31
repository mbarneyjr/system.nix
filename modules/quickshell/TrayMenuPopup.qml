pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

PopupPanel {
    id: popup

    property var item: null
    property var submenu: null

    title: popup.submenu ? popup.submenu.text : popup.item ? popup.item.title : ""
    onVisibleChanged: {
        if (!popup.visible)
            popup.submenu = null;
    }

    QsMenuOpener {
        id: opener

        menu: popup.submenu ?? (popup.item ? popup.item.menu : null)
    }

    Column {
        width: parent.width

        PopupRow {
            visible: popup.submenu !== null
            label: "‹ Back"
            onClicked: popup.submenu = null
        }

        Repeater {
            model: opener.children

            Item {
                id: entry

                required property var modelData

                width: parent.width
                height: entry.modelData.isSeparator ? Theme.spacing : Theme.rowHeight

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: entry.modelData.isSeparator
                    x: Theme.spacing
                    width: parent.width - Theme.spacing * 2
                    height: Theme.borderWidth
                    color: Theme.panelBorder
                }

                PopupRow {
                    visible: !entry.modelData.isSeparator
                    enabled: entry.modelData.enabled
                    opacity: entry.modelData.enabled ? 1 : 0.5
                    label: entry.modelData.text
                    detail: entry.modelData.hasChildren ? "›" : entry.modelData.checkState === Qt.Checked ? "" : ""
                    onClicked: {
                        if (entry.modelData.hasChildren) {
                            popup.submenu = entry.modelData;
                        } else {
                            entry.modelData.triggered();
                            popup.visible = false;
                        }
                    }
                }
            }
        }
    }
}
