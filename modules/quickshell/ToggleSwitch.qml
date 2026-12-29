import QtQuick

Rectangle {
    id: toggle

    required property bool on

    width: Theme.iconSize * 2
    height: Theme.iconSize
    radius: height / 2
    color: toggle.on ? Theme.accent : Theme.panelBorder

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: toggle.on ? parent.width - width - 2 : 2
        width: parent.height - 4
        height: parent.height - 4
        radius: height / 2
        color: Theme.text
    }
}
