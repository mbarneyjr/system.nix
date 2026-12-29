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

    function boxText(): string {
        const border = "\u2500".repeat(screen.boxColumns + 5);
        const content = screen.busy ? screen.spinnerFrames[screen.spinnerFrame] : "\u2022".repeat(Math.min(input.text.length, screen.boxColumns));
        return "\u250c" + border + "\u2510\n\u2502 \uf023  " + content.padEnd(screen.boxColumns) + " \u2502\n\u2514" + border + "\u2518";
    }

    color: "black"

    Timer {
        interval: 80
        repeat: true
        running: screen.busy
        onTriggered: screen.spinnerFrame = (screen.spinnerFrame + 1) % screen.spinnerFrames.length
    }

    Column {
        anchors.centerIn: parent
        spacing: screen.textFont.pixelSize * 2

        NixosLogo {
            anchors.horizontalCenter: parent.horizontalCenter
            textFont: screen.textFont
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Qt.rgba(0.85, 0.85, 0.85, 1)
            font: screen.textFont
            text: screen.boxText()
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Qt.rgba(0.5, 0.5, 0.5, 1)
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
