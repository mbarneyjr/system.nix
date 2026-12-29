import QtQuick
import Quickshell
import Quickshell.Services.Greetd

ShellRoot {
    id: root

    property string passphrase: ""
    property string message: ""

    function submit(passphrase: string): void {
        if (Greetd.state !== GreetdState.Inactive)
            return;
        root.passphrase = passphrase;
        root.message = "";
        Greetd.createSession(Quickshell.env("GREETER_USER"));
    }

    Connections {
        target: Greetd

        function onAuthMessage(message: string, error: bool, responseRequired: bool, echoResponse: bool): void {
            if (responseRequired)
                Greetd.respond(root.passphrase);
            else
                root.message = message.trim();
        }

        function onAuthFailure(message: string): void {
            root.passphrase = "";
            if (root.message === "")
                root.message = "Wrong password";
        }

        function onError(error: string): void {
            root.passphrase = "";
            if (root.message === "")
                root.message = "Login error";
        }

        function onReadyToLaunch(): void {
            root.passphrase = "";
            Greetd.launch([Quickshell.env("GREETER_SESSION")]);
        }
    }

    FloatingWindow {
        color: "black"

        PassphraseScreen {
            anchors.fill: parent
            busy: Greetd.state !== GreetdState.Inactive
            message: root.message
            onSubmitted: passphrase => root.submit(passphrase)
        }
    }
}
