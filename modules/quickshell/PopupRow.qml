import QtQuick

Rectangle {
    id: row

    required property string label
    property string icon: ""
    property string detail: ""
    property bool active: false
    property bool toggle: false

    signal clicked
    signal secondaryClicked

    width: parent ? parent.width : 0
    height: Theme.rowHeight
    color: area.containsMouse ? Theme.selection : "transparent"

    Text {
        id: iconText

        anchors.left: parent.left
        anchors.leftMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.iconSize
        visible: row.icon !== ""
        color: row.active ? Theme.accent : Theme.textDim
        font.family: Theme.iconFont
        font.pixelSize: Theme.largeTextSize
        text: row.icon
    }

    Label {
        anchors.left: row.icon !== "" ? iconText.right : parent.left
        anchors.right: row.toggle ? toggleSwitch.left : detailText.left
        anchors.leftMargin: Theme.spacing
        anchors.rightMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: row.label
    }

    Label {
        id: detailText

        anchors.right: parent.right
        anchors.rightMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
        visible: !row.toggle
        color: Theme.textDim
        text: row.detail
    }

    ToggleSwitch {
        id: toggleSwitch

        anchors.right: parent.right
        anchors.rightMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
        visible: row.toggle
        on: row.active
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                row.secondaryClicked();
            else
                row.clicked();
        }
    }
}
