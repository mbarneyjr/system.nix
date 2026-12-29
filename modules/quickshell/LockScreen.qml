pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland

Scope {
    id: root

    property string passphrase: ""
    property string message: ""

    function submit(passphrase: string): void {
        if (pam.active)
            return;
        root.passphrase = passphrase;
        root.message = "";
        pam.start();
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            root.message = "";
            sessionLock.locked = true;
        }
    }

    PamContext {
        id: pam

        config: "quickshell"
        onPamMessage: {
            if (pam.responseRequired)
                pam.respond(root.passphrase);
            else
                root.message = pam.message.trim();
        }
        onCompleted: result => {
            root.passphrase = "";
            if (result === PamResult.Success)
                sessionLock.locked = false;
            else if (root.message === "")
                root.message = "Wrong password";
        }
        onError: {
            root.passphrase = "";
            root.message = "Authentication error";
        }
    }

    WlSessionLock {
        id: sessionLock

        WlSessionLockSurface {
            color: "black"

            PassphraseScreen {
                anchors.fill: parent
                busy: pam.active
                message: root.message
                onSubmitted: passphrase => root.submit(passphrase)
            }
        }
    }
}
