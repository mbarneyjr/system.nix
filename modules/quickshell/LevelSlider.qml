import QtQuick

Item {
    id: slider

    required property string icon
    required property real value

    signal moved(value: real)
    signal iconClicked

    width: parent ? parent.width : 0
    height: Theme.rowHeight

    Text {
        id: iconText

        anchors.left: parent.left
        anchors.leftMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.iconSize
        color: Theme.accent
        font.family: Theme.iconFont
        font.pixelSize: Theme.largeTextSize
        text: slider.icon

        MouseArea {
            anchors.fill: parent
            onClicked: slider.iconClicked()
        }
    }

    Label {
        id: percent

        anchors.right: parent.right
        anchors.rightMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.rowHeight + Theme.spacing
        horizontalAlignment: Text.AlignRight
        color: Theme.textDim
        text: Math.round(slider.value * 100) + "%"
    }

    Rectangle {
        id: track

        anchors.left: iconText.right
        anchors.right: percent.left
        anchors.leftMargin: Theme.spacing
        anchors.rightMargin: Theme.spacing
        anchors.verticalCenter: parent.verticalCenter
        height: 4
        color: Theme.panelBorder

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, slider.value))
            height: parent.height
            color: Theme.accent
        }
    }

    MouseArea {
        anchors.left: track.left
        anchors.right: track.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        onPressed: mouse => slider.moved(Math.max(0, Math.min(1, mouse.x / width)))
        onPositionChanged: mouse => slider.moved(Math.max(0, Math.min(1, mouse.x / width)))
    }
}
