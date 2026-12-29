import QtQuick

Rectangle {
    id: screen

    property bool busy: false
    property string message: ""
    readonly property font textFont: Qt.font({
        family: "IoskeleyMono Nerd Font Mono",
        bold: true,
        pixelSize: 20
    })
    readonly property var spinnerFrames: ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"]
    property int spinnerFrame: 0

    readonly property int boxColumns: 30

    signal submitted(passphrase: string)

    color: "black"

    Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        source: "blurred-wallpaper.png"
    }

    Timer {
        interval: 80
        repeat: true
        running: screen.busy
        onTriggered: screen.spinnerFrame = (screen.spinnerFrame + 1) % screen.spinnerFrames.length
    }

    Column {
        anchors.centerIn: parent
        spacing: screen.textFont.pixelSize * 2

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "nixos-logo.svg"
            sourceSize: Qt.size(screen.textFont.pixelSize * 12, screen.textFont.pixelSize * 12)
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: boxMetrics.advanceWidth + screen.textFont.pixelSize * 2
            height: Math.round(screen.textFont.pixelSize * 2.4)
            color: "transparent"
            border.color: Qt.rgba(0.85, 0.85, 0.85, 1)
            border.width: 2

            TextMetrics {
                id: boxMetrics

                font: screen.textFont
                text: "  " + "•".repeat(screen.boxColumns)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                x: screen.textFont.pixelSize
                color: Qt.rgba(0.85, 0.85, 0.85, 1)
                font: screen.textFont
                text: "  " + (screen.busy ? screen.spinnerFrames[screen.spinnerFrame] : "•".repeat(Math.min(input.text.length, screen.boxColumns - 1)) + "█")
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Qt.rgba(0.85, 0.85, 0.85, 1)
            font: screen.textFont
            text: screen.message === "" ? " " : screen.message
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        cursorShape: Qt.BlankCursor
    }

    TextInput {
        id: input

        width: 0
        height: 0
        focus: true
        echoMode: TextInput.NoEcho
        readOnly: screen.busy

        Component.onCompleted: input.forceActiveFocus()
        Keys.onEscapePressed: input.text = ""
        Keys.onReturnPressed: {
            const passphrase = input.text;
            input.text = "";
            screen.submitted(passphrase);
        }
    }
}
