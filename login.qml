//@ pragma IconTheme breeze-dark
// Login screen: the same as the lock screen, before there is any session. greetd starts it through login.sh and checks the password.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland

ShellRoot {
    id: root
    readonly property bool isLogin: true
    readonly property bool isPreview: (Quickshell.env("LOGIN_PREVIEW") ?? "") !== ""

    // What LockScreen.qml needs, as in lock.qml.
    property string password: ""
    property bool isChecking: false
    property bool isUnlocked: false
    property string failure: ""
    // What the system asks for after the password, such as a code; empty for the password.
    property string question: ""
    signal rejected()

    readonly property var users: Users.all
    property string user: users.some(u => u.id === saved.user) ? saved.user : users[0]?.id ?? ""
    readonly property string userName: Users.name(user)
    // [{ id, name, command, environment }], from login-sessions.py.
    property var sessions: []
    // The last one that this person used; at first, this one.
    property string chosenSession: ""
    readonly property var session: [chosenSession, saved.sessions[user], "umbriel"].map(id => sessions.find(s => s.id === id)).find(s => s) ?? sessions[0] ?? null

    Component.onCompleted: {
        Appearance.isLockScreen = true;
        ScreenKeyboard.isOwn = true;
        if (!isPreview) {
            // With the scale of each screen, as in the session.
            Screens.read();
        }
    }
    onPasswordChanged: {
        if (password !== "") {
            failure = "";
        }
    }
    function chooseUser(id) {
        Greetd.cancelSession();
        question = "";
        password = "";
        failure = "";
        chosenSession = "";
        user = id;
    }
    function check() {
        // It can be empty: some accounts have no password.
        if (isChecking || isUnlocked || user === "") {
            return;
        }
        if (!Greetd.available || !session) {
            reject(Translations.t.cannotLogIn);
            return;
        }
        isChecking = true;
        if (question !== "") {
            answer();
        } else {
            Greetd.createSession(user);
        }
    }
    function answer() {
        const text = password;
        question = "";
        password = "";
        isPasswordSent = true;
        Greetd.respond(text);
    }
    property bool isPasswordSent: false
    function reject(reason) {
        isChecking = false;
        isPasswordSent = false;
        question = "";
        password = "";
        failure = reason;
        rejected();
    }
    Connections {
        target: Greetd
        // The session starts when this one ends. What happens to Quickshell from here on does not matter.
        function onLaunched() {
            if (Quickshell.env("LOGIN_DONE")) {
                Quickshell.execDetached(["touch", Quickshell.env("LOGIN_DONE")]);
            }
            lock.locked = false;
            quitting.start();
        }
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!responseRequired) {
                root.failure = message;
            } else if (!root.isPasswordSent) {
                root.answer();
            } else {
                root.question = message.replace(/:?\s*$/, "") || Translations.t.password;
                root.isChecking = false;
            }
        }
        function onAuthFailure(message) { root.reject(Translations.t.wrongPassword); }
        function onError(error) {
            // After a wrong password there is another one, of closing what is already closed.
            if (root.isChecking || root.isUnlocked) {
                root.isUnlocked = false;
                root.reject(Translations.t.cannotLogIn);
            }
        }
        function onReadyToLaunch() {
            root.password = "";
            root.isChecking = false;
            root.isUnlocked = true;
            saved.sessions = Object.assign({}, saved.sessions, { [root.user]: root.session.id });
            saved.user = root.user;
            memory.writeAdapter();
            leaving.start();
        }
    }
    // As long as LockScreen.qml takes to fade out.
    Timer {
        id: leaving
        interval: 180
        onTriggered: Greetd.launch(root.session.command, root.session.environment, false)
    }
    // Quickshell 0.3.2 ends with an error if it quits while it is locked, and login.sh would show this again. This gives it time to unlock.
    Timer {
        id: quitting
        interval: 60
        onTriggered: Qt.quit()
    }

    // Each person's wallpaper, color and keyboards, where LoginLook.qml leaves them.
    Binding { target: Settings; property: "folder"; value: `${Quickshell.env("LOGIN_LOOKS") || "/var/lib/umbriel-edit/login"}/${root.user}`; when: root.user !== "" }
    readonly property string layouts: JSON.stringify([Settings.keyboardLayouts, Settings.keyboardLayout])
    onLayoutsChanged: {
        if (Keyboard.isReady && Settings.keyboardLayouts.length > 0) {
            Keyboard.apply([...Settings.keyboardLayouts], Settings.keyboardLayout);
        }
    }

    FileView {
        id: memory
        path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/umbriel-edit/login.json`
        blockLoading: true
        blockWrites: true
        printErrors: false
        JsonAdapter {
            id: saved
            property string user: ""
            // The last one of each person: { user: session }.
            property var sessions: ({})
        }
    }
    Process {
        running: true
        command: ["python3", "-I", Quickshell.shellPath("login-sessions.py")]
        stdout: StdioCollector { onStreamFinished: root.sessions = JSON.parse(text) }
    }

    // Whether this computer can go to its BIOS (UEFI) by itself. Old ones cannot.
    property bool hasFirmwareSetup: false
    Process {
        running: true
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanRebootToFirmwareSetup"]
        stdout: StdioCollector { onStreamFinished: root.hasFirmwareSetup = text.includes('"yes"') }
    }

    // The other disks that it can start from: [{ id, name }], or null if that cannot be chosen from here.
    property var startDisks: null
    readonly property string startDisksProgram: Quickshell.shellPath("boot-disks.py")
    function readStartDisks() {
        readingDisks.running = true;
    }
    function startFrom(id) {
        if (!isPreview) {
            // pkexec refuses the shell of the user of greetd, which is none.
            choosingDisk.command = ["env", "-u", "SHELL", "pkexec", startDisksProgram, "set", id];
            choosingDisk.running = true;
        }
    }
    Process {
        id: readingDisks
        running: true
        command: [root.startDisksProgram, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const disks = JSON.parse(text || "null");
                // The same list again would close what is pointed at.
                if (JSON.stringify(disks) !== JSON.stringify(root.startDisks)) {
                    root.startDisks = disks;
                }
            }
        }
    }
    Process {
        id: choosingDisk
        onExited: code => {
            if (code === 0) {
                Quickshell.execDetached(["systemctl", "reboot"]);
            } else {
                root.reject(Translations.t.startDiskFailed);
            }
        }
    }

    ScreenOff { minutes: 5; isAllowed: !root.isPreview }

    // Locked as well: nothing else in this Umbriel can be reached.
    WlSessionLock {
        id: lock
        locked: !root.isPreview
        // For login.sh to know that there is something to see.
        onSecureChanged: {
            if (secure && Quickshell.env("LOGIN_READY")) {
                Quickshell.execDetached(["touch", Quickshell.env("LOGIN_READY")]);
            }
        }
        WlSessionLockSurface {
            color: Theme.background
            LockScreen { anchors.fill: parent; session: root }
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
            WlrLayershell.namespace: "shell-login-preview"
            LockScreen { anchors.fill: parent; session: root; onEscaped: Qt.exit(0) }
        }
    }
}
