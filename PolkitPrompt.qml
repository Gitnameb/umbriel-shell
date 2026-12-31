import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland

// Asks for the password when a program needs permission to change the system. polkit checks it: the shell only passes it on, and
// does not keep it. It is a window of its own, like that of WifiPassword.qml, so that nothing typed here can end up in another application.
// If a second request arrives with one open, Quickshell (seen in 0.3.0, and in the code of 0.3.2) forgets the first one: its program keeps waiting until it is closed.
Scope {
    id: scope
    readonly property var agent: loader.item
    readonly property bool isAsking: (agent?.flow ?? null) !== null

    LazyLoader {
        id: loader
        active: true
        PolkitAgent {}
    }
    // If another program was already asking when the shell started, Quickshell does not try again, not even when it reloads: only a new agent does.
    Timer {
        interval: 1000
        running: true
        onTriggered: {
            if (!loader.active) {
                loader.active = true;
            } else if (!scope.agent.isRegistered) {
                loader.active = false;
                // The old one has to be gone first.
                start();
            }
        }
    }

    // The window only exists while it asks.
    LazyLoader {
        active: scope.isAsking
        PanelWindow {
            id: root
            readonly property var flow: scope.agent?.flow ?? null
            // Fingerprints and the like ask for nothing: they only tell what to do.
            readonly property bool asks: flow?.isResponseRequired ?? false
            readonly property string about: flow?.supplementaryMessage ?? ""
            readonly property bool isWrong: (flow?.failed ?? false) && !isChecking
            property bool isChecking: false

            function submit() {
                if (asks) {
                    isChecking = true;
                    // What it shows does not depend on this any more.
                    const answer = input.text;
                    input.text = "";
                    flow.submit(answer);
                }
            }
            function cancel() {
                flow?.cancelAuthenticationRequest();
            }
            // Another request can come right after, without closing.
            onFlowChanged: {
                input.text = "";
                isChecking = false;
                input.forceActiveFocus();
            }
            onAsksChanged: {
                if (asks) {
                    isChecking = false;
                    input.forceActiveFocus();
                }
            }

            Component.onCompleted: ScreenKeyboard.covers += 1
            Component.onDestruction: ScreenKeyboard.covers -= 1
            anchors { top: true; bottom: true; left: true; right: true }
            // Above the on-screen keyboard, to type with it.
            margins.bottom: ScreenKeyboard.coveredHeight
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
            PanelRegion { id: blurred; panel: panel }
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "shell-polkit"

            // Clicks outside do nothing, not to cancel by accident what is being done.
            MouseArea { anchors.fill: parent }

            Rectangle {
                id: panel
                anchors.centerIn: parent
                width: 360
                height: content.implicitHeight + 36
                radius: Theme.radius + 4
                color: Theme.panel
                border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
                PanelBorder { z: 1; radius: parent.radius }

                Column {
                    id: content
                    layer.enabled: Appearance.hasTextShadow
                    layer.effect: TextShadow {}
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 12
                    Row {
                        spacing: 8
                        Glyph { name: "lock" }
                        Text {
                            text: Translations.t.permissionNeeded
                            color: Theme.text
                            font { family: Theme.fontFamily; pixelSize: 15 }
                        }
                    }
                    Text {
                        width: parent.width
                        text: root.flow?.message ?? ""
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: 8
                        elide: Text.ElideRight
                        color: Theme.mutedText
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                    }
                    Text {
                        // Only when it is not one's own password.
                        visible: text !== ""
                        width: parent.width
                        text: {
                            const who = root.flow?.selectedIdentity;
                            return !who || who.string === Quickshell.env("USER") ? "" : Translations.t.passwordOf.arg(who.displayName);
                        }
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.text
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                    }
                    Rectangle {
                        width: parent.width
                        height: 34
                        radius: Theme.radius
                        color: Theme.surface
                        border { width: 1; color: root.isWrong ? Theme.warning : Theme.highlight }
                        TextInput {
                            id: input
                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                            verticalAlignment: TextInput.AlignVCenter
                            focus: true
                            clip: true
                            readOnly: !root.asks
                            echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                            color: Theme.text
                            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                            Keys.onEscapePressed: root.cancel()
                            onAccepted: root.submit()
                            Text {
                                visible: input.text === ""
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                // What polkit asks for is in the language of the system, and nearly always the password.
                                text: root.isChecking ? Translations.t.checking : root.flow?.responseVisible ? root.flow.inputPrompt : Translations.t.password
                                color: Theme.mutedText
                                font: input.font
                            }
                        }
                    }
                    Text {
                        visible: text !== ""
                        width: parent.width
                        text: root.about !== "" ? root.about : root.isWrong ? Translations.t.wrongPassword : ""
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: root.isWrong || (root.flow?.supplementaryIsError ?? false) ? Theme.warning : Theme.mutedText
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                    }
                    Row {
                        anchors.right: parent.right
                        spacing: 4
                        ShellButton { text: Translations.t.cancel; onClicked: root.cancel() }
                        ShellButton {
                            text: Translations.t.allow
                            enabled: root.asks && input.text !== ""
                            textColor: enabled ? Theme.accentText : Theme.mutedText
                            onClicked: root.submit()
                        }
                    }
                }
            }
        }
    }
}
