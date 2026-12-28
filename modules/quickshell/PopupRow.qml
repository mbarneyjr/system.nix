import QtQuick

Rectangle {
    id: row

    required property string label
    property string icon: ""
    property string detail: ""
    property bool active: false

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
        color: row.active ? Theme.accent : Theme.textDim
        font.family: Theme.iconFont
        font.pixelSize: Theme.largeTextSize
        text: row.icon
    }

    Label {
        anchors.left: iconText.right
        anchors.right: detailText.left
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
        color: Theme.textDim
        text: row.detail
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
