import QtQuick

Item {
    id: item

    required property string icon
    property string label: ""

    signal clicked
    signal scrolled(delta: int)

    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight

    Row {
        id: content

        spacing: Theme.spacing / 2

        Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.text
            font.family: Theme.iconFont
            font.pixelSize: Theme.barIconSize
            text: item.icon
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: item.label !== ""
            text: item.label
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: item.clicked()
        onWheel: wheel => item.scrolled(wheel.angleDelta.y)
    }
}
