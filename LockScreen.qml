import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

// What the lock screen shows on each screen: time, password, what is playing and how many notifications there are. The login screen is
// the same one, with what there is before a session instead of the last two.
Item {
    id: root
    // The root of lock.qml or of login.qml.
    required property var session
    // Escape, with nothing typed.
    signal escaped()

    // 0 is the wallpaper as in the desktop, and 1 everything in its place.
    property real presence: 0
    Component.onCompleted: {
        presence = 1;
        field.forceActiveFocus();
    }
    Connections {
        target: root.session
        function onIsUnlockedChanged() { root.presence = root.session.isUnlocked ? 0 : 1; }
        function onRejected() { shake.restart(); }
        function onPasswordChanged() {
            if (field.text !== root.session.password) {
                field.text = root.session.password;
            }
        }
    }
    Behavior on presence { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#23263a" }
            GradientStop { position: 1; color: "#101016" }
        }
    }
    Image {
        id: wallpaper
        anchors.fill: parent
        source: Settings.wallpaperUrl
        sourceSize: Qt.size(root.width, root.height)
        fillMode: Image.PreserveAspectCrop
        // From the first moment, not to show anything else before.
        asynchronous: false
        visible: false
    }
    MultiEffect {
        visible: wallpaper.status === Image.Ready
        anchors.fill: parent
        source: wallpaper
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 48
        blur: root.presence
        brightness: -0.12 * root.presence
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: 0.3 * root.presence }

    // The on-screen keyboard writes in the password directly.
    readonly property string screenName: QsWindow.window?.screen?.name ?? ""
    readonly property bool hasKeyboard: ScreenKeyboard.isOpen && ScreenKeyboard.rows.length > 0 && !session.isUnlocked
        && (ScreenKeyboard.output === screenName || screenName === "")
    function type(order) {
        const position = field.cursorPosition;
        if (field.readOnly || order.modifiers.length > 0) {
            return;
        }
        if (order.text) {
            field.insert(position, order.text);
        } else if (order.key === "BackSpace" && position > 0) {
            field.remove(position - 1, position);
        } else if (order.key === "Return") {
            session.check();
        }
    }
    Connections {
        target: root.hasKeyboard ? ScreenKeyboard : null
        function onTyped(order) { root.type(order); }
    }

    // A click anywhere goes back to the password.
    MouseArea { anchors.fill: parent; onClicked: root.closeLists() }
    function closeLists() {
        people.isOpen = false;
        if (loginTools.item) {
            loginTools.item.close();
        }
        field.forceActiveFocus();
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(root.height * 0.16)
        opacity: root.presence
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale().toString(clock.date, "HH:mm")
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Math.round(Math.min(root.height * 0.14, 150)); weight: Font.DemiBold }
        }
        Text {
            readonly property string date: Qt.locale().toString(clock.date, Qt.locale().dateFormat(Locale.LongFormat).replace(/[,.]?\s*('de'\s*)?y+\s*$/, ""))
            anchors.horizontalCenter: parent.horizontalCenter
            text: date.charAt(0).toUpperCase() + date.slice(1)
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: 20; weight: Font.Medium }
        }
    }

    Row {
        visible: Battery.available
        anchors { top: parent.top; right: parent.right; margins: 24 }
        spacing: 8
        opacity: root.presence
        BatteryIcon { anchors.verticalCenter: parent.verticalCenter; size: 1.2 }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Battery.levelText
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: 15; weight: Font.Medium }
        }
    }

    Column {
        id: entry
        anchors.horizontalCenter: parent.horizontalCenter
        // Above the keyboard.
        y: Math.round(root.hasKeyboard ? Math.min(boxPlace, keyboard.place - height - 8) : boxPlace)
        readonly property real boxPlace: root.height * 0.56 - people.height - spacing
        Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        spacing: 12
        opacity: root.presence

        LoginChoice {
            id: people
            anchors.horizontalCenter: parent.horizontalCenter
            isCentered: true
            fontSize: 17
            options: root.session.isLogin ? root.session.users : []
            chosen: root.session.isLogin ? root.session.user : root.session.userName
            enabled: !root.session.isChecking && !root.session.isUnlocked
            onPicked: id => {
                root.session.chooseUser(id);
                field.forceActiveFocus();
            }
        }
        Rectangle {
            id: box
            property real shift: 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: shift
            width: 300
            height: 52
            radius: 26
            color: Qt.alpha(Theme.background, 0.6)
            border { width: 2; color: root.session.failure !== "" ? Theme.warning : field.text !== "" ? Theme.accent : Qt.alpha(Theme.text, 0.15) }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: box; property: "shift"; to: -10; duration: 50 }
                NumberAnimation { target: box; property: "shift"; to: 9; duration: 80 }
                NumberAnimation { target: box; property: "shift"; to: -5; duration: 70 }
                NumberAnimation { target: box; property: "shift"; to: 0; duration: 60 }
            }

            TextInput {
                id: field
                anchors { fill: parent; leftMargin: 52; rightMargin: 52 }
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                readOnly: root.session.isChecking || root.session.isUnlocked
                echoMode: TextInput.Password
                passwordCharacter: "●"
                maximumLength: 256
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                opacity: readOnly ? 0.5 : 1
                color: Theme.text
                cursorVisible: false
                cursorDelegate: Item {}
                font { family: Theme.fontFamily; pixelSize: 13; letterSpacing: 4 }
                onTextChanged: root.session.password = text
                onAccepted: root.session.check()
                Keys.onEscapePressed: {
                    if (text === "") {
                        root.escaped();
                    }
                    text = "";
                }
                // There is no way to ask for it, but a letter that comes out as a capital without Shift tells.
                Keys.onPressed: event => {
                    const letter = event.text;
                    if (event.key === Qt.Key_CapsLock) {
                        capsLock.isOn = !capsLock.isOn && capsLock.isKnown;
                    } else if (letter.length === 1 && letter.toLowerCase() !== letter.toUpperCase()) {
                        capsLock.isKnown = true;
                        capsLock.isOn = (letter === letter.toUpperCase()) !== ((event.modifiers & Qt.ShiftModifier) !== 0);
                    }
                }
            }
            IconButton {
                anchors { left: parent.left; leftMargin: 7; verticalCenter: parent.verticalCenter }
                width: 38
                height: 38
                radius: 19
                activeFocusOnTab: false
                glyph: "keyboard"
                tint: root.hasKeyboard ? Theme.accent : Theme.text
                quiet: !root.hasKeyboard
                onClicked: {
                    ScreenKeyboard.toggle(root.screenName);
                    field.forceActiveFocus();
                }
            }
            Text {
                visible: field.text === ""
                anchors.centerIn: parent
                text: root.session.isChecking ? "" : root.session.question || Translations.t.password
                color: Qt.alpha(Theme.text, 0.6)
                font { family: Theme.fontFamily; pixelSize: 14 }
            }
            Rectangle {
                visible: field.text !== ""
                anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
                width: 38
                height: 38
                radius: 19
                color: Theme.accent
                opacity: root.session.isChecking ? 0.5 : 1
                Glyph { anchors.centerIn: parent; name: "chevron-right"; color: Theme.background }
                MouseArea { anchors.fill: parent; onClicked: root.session.check() }
            }
        }
        Rectangle {
            id: capsLock
            property bool isKnown: false
            property bool isOn: false
            anchors.horizontalCenter: parent.horizontalCenter
            // It keeps its place, so that nothing moves when it comes.
            opacity: message.text !== "" ? 1 : 0
            width: message.implicitWidth + 24
            height: 26
            radius: 13
            color: Qt.alpha(Theme.background, 0.7)
            Text {
                id: message
                anchors.centerIn: parent
                text: root.session.failure || (capsLock.isOn ? Translations.t.capsLockOn : "")
                color: root.session.failure !== "" ? Theme.warning : Theme.caution
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.Medium }
            }
        }
        // A password typed with another layout is a wrong one.
        Row {
            readonly property var names: Umbriel.keyboardLayouts?.names ?? []
            visible: names.length > 1
            anchors.horizontalCenter: parent.horizontalCenter
            ShellButton {
                glyph: "globe"
                text: parent.names[Umbriel.keyboardLayouts?.current_index ?? 0] ?? ""
                onClicked: Umbriel.action("keyboard-layout-next")
            }
        }
    }

    // Before the session there is neither music nor notifications.
    Loader {
        active: !root.session.isLogin
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Math.round(root.height * 0.05) }
        opacity: root.hasKeyboard ? 0 : root.presence
        enabled: !root.hasKeyboard
        Behavior on opacity { NumberAnimation { duration: 120 } }
        sourceComponent: Column {
            spacing: 14

            Row {
                // Written by Notifications.qml, in the shell.
                readonly property int unseen: parseInt(count.text()) || 0
                visible: unseen > 0
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Glyph { anchors.verticalCenter: parent.verticalCenter; name: "bell" }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.unseen === 1 ? Translations.t.oneNotification : Translations.t.someNotifications.arg(parent.unseen)
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.Medium }
                }
                FileView {
                    id: count
                    path: `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-edit-notifications`
                    watchChanges: true
                    blockLoading: true
                    printErrors: false
                    onFileChanged: reload()
                }
            }
            Rectangle {
                visible: Music.current !== null
                anchors.horizontalCenter: parent.horizontalCenter
                width: 380
                height: 68
                radius: 20
                color: Qt.alpha(Theme.background, 0.6)
                Cover {
                    id: cover
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 48
                    height: 48
                    radius: 12
                    source: Music.current?.trackArtUrl ?? ""
                    isLive: Music.isLive
                }
                Column {
                    anchors { left: cover.right; leftMargin: 12; right: controls.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Text {
                        width: parent.width
                        text: Music.current?.trackTitle ?? ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.text
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.DemiBold }
                    }
                    Text {
                        width: parent.width
                        text: Music.artist(Music.current)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Qt.alpha(Theme.text, 0.7)
                        font { family: Theme.fontFamily; pixelSize: 11 }
                    }
                }
                Row {
                    id: controls
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    IconButton { activeFocusOnTab: false; glyph: "previous"; enabled: Music.current?.canGoPrevious ?? false; opacity: enabled ? 1 : 0.35; onClicked: Music.previous() }
                    IconButton { activeFocusOnTab: false; glyph: Music.current?.isPlaying ? "pause" : "play"; onClicked: Music.toggle() }
                    IconButton { activeFocusOnTab: false; glyph: "next"; enabled: Music.current?.canGoNext ?? false; opacity: enabled ? 1 : 0.35; onClicked: Music.next() }
                }
            }
        }
    }

    Loader {
        id: loginTools
        active: root.session.isLogin
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 20 }
        height: 34
        opacity: root.hasKeyboard ? 0 : root.presence
        enabled: !root.hasKeyboard && !root.session.isUnlocked
        Behavior on opacity { NumberAnimation { duration: 120 } }
        sourceComponent: Item {
            readonly property bool isOpen: desktops.isOpen || disks.isOpen
            function close() {
                desktops.isOpen = false;
                disks.isOpen = false;
            }
            LoginChoice {
                id: desktops
                visible: hasChoice
                glyph: "screen"
                options: root.session.sessions
                chosen: root.session.session?.id ?? ""
                onPicked: id => {
                    root.session.chosenSession = id;
                    field.forceActiveFocus();
                }
            }
            Row {
                anchors.right: parent.right
                spacing: 4
                LoginChoice {
                    id: disks
                    visible: root.session.startDisks !== null
                    glyph: "usb"
                    label: Translations.t.startFrom
                    emptyText: Translations.t.noStartDisks
                    isAtRight: true
                    options: root.session.startDisks ?? []
                    onPicked: id => root.session.startFrom(id)
                    // One can be connected at any time.
                    Timer { interval: 2000; running: disks.isOpen; repeat: true; triggeredOnStart: true; onTriggered: root.session.readStartDisks() }
                }
                Repeater {
                    model: [
                        ...(root.session.hasFirmwareSetup ? [{ glyph: "cpu", name: Translations.t.enterFirmware, command: ["reboot", "--firmware-setup"] }] : []),
                        { glyph: "restart", name: Translations.t.restart, command: ["reboot"] },
                        { glyph: "power", name: Translations.t.shutDown, command: ["poweroff"] }
                    ]
                    ShellButton {
                        required property var modelData
                        implicitHeight: 34
                        radius: 17
                        padding: 12
                        glyph: modelData.glyph
                        text: modelData.name
                        onClicked: {
                            if (!root.session.isPreview) {
                                Quickshell.execDetached(["systemctl", ...modelData.command]);
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: keyboard
        readonly property int place: root.height - height - 12
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.hasKeyboard ? place : place + 60
        width: Math.min(root.width - 16, Math.round(620 + (root.width - 636) * ScreenKeyboard.size))
        height: keys.implicitHeight
        radius: 18
        color: Qt.alpha(Theme.background, 0.7)
        visible: opacity > 0
        enabled: root.hasKeyboard
        opacity: root.hasKeyboard ? 1 : 0
        Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 120 } }
        ScreenKeyboardKeys {
            id: keys
            anchors.fill: parent
            hasTools: false
            // The time and the password stay on sight.
            maximumHeight: root.height * 0.42
        }
    }
}
