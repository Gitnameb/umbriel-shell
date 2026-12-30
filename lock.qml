//@ pragma IconTheme breeze-dark
// Lock screen. It is a program of its own, started by lock.sh, so that nothing that happens to the shell can affect it.
import QtQuick
import Quickshell
import Quickshell.Services.Pam
import Quickshell.Wayland

ShellRoot {
    id: root
    readonly property bool isLogin: false
    readonly property string userName: Users.own
    readonly property string question: ""
    readonly property bool isPreview: (Quickshell.env("LOCK_PREVIEW") ?? "") !== ""
    // The same one on every screen.
    property string password: ""
    property bool isChecking: false
    property bool isUnlocked: false
    // Translated reason of the last failure; empty without any.
    property string failure: ""
    signal rejected()

    Component.onCompleted: {
        Appearance.isLockScreen = true;
        ScreenKeyboard.isOwn = true;
    }
    onPasswordChanged: {
        if (password !== "") {
            failure = "";
        }
    }
    function check() {
        if (password === "" || isChecking || isUnlocked) {
            return;
        }
        isChecking = true;
        if (!pam.start()) {
            reject(Translations.t.cannotCheckPassword);
        }
    }
    function reject(reason) {
        isChecking = false;
        password = "";
        failure = reason;
        rejected();
    }

    PamContext {
        id: pam
        configDirectory: Quickshell.shellPath("pam")
        config: "lock"
        onPamMessage: {
            if (responseRequired) {
                respond(root.password);
            }
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.password = "";
                root.isChecking = false;
                root.isUnlocked = true;
                leaving.start();
            } else {
                root.reject(result === PamResult.Error ? Translations.t.cannotCheckPassword : Translations.t.wrongPassword);
            }
        }
    }
    // As long as LockScreen.qml takes to fade out.
    Timer {
        id: leaving
        interval: 180
        onTriggered: {
            lock.locked = false;
            Qt.exit(0);
        }
    }

    // Sooner than in the desktop, as there is nothing to see, unless they are never turned off.
    ScreenOff { minutes: Settings.screenOffAfter > 0 ? Math.min(1, Settings.screenOffAfter) : 0; isAllowed: !root.isPreview && !alarmState.isRinging }
    // An alarm turns them on.
    LockAlarm { id: alarmState }

    WlSessionLock {
        id: lock
        locked: !root.isPreview
        onLockedChanged: {
            // Umbriel refused: something else has locked it.
            if (!locked && !root.isUnlocked) {
                Qt.exit(3);
            }
        }
        // For suspend.sh to know that nothing can be seen any more.
        onSecureChanged: {
            if (secure && Quickshell.env("LOCK_READY")) {
                Quickshell.execDetached(["touch", Quickshell.env("LOCK_READY")]);
            }
        }
        WlSessionLockSurface {
            color: Theme.background
            LockScreen { anchors.fill: parent; session: root }
            LockAlarm { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.7 }
        }
    }
    LazyLoader {
        active: root.isPreview
        PanelWindow {
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Theme.background
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "shell-lock-preview"
            LockScreen { anchors.fill: parent; session: root; onEscaped: Qt.exit(0) }
            LockAlarm { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.7 }
        }
    }
}
