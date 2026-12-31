import QtQuick
import Quickshell
import Quickshell.Wayland

// Asks for the password of an encrypted memory. udisks checks it, and it is not kept.
LazyLoader {
    active: Disks.asking !== null
    PanelWindow {
        id: root
        property bool isChecking: false
        function submit() {
            if (input.text !== "" && !isChecking) {
                isChecking = true;
                Disks.unlock(input.text);
                input.text = "";
            }
        }
        function cancel() {
            Disks.asking = null;
        }
        Connections {
            target: Disks
            function onIsWrongChanged() {
                if (Disks.isWrong) {
                    root.isChecking = false;
                }
            }
        }
        Component.onCompleted: {
            ScreenKeyboard.covers += 1;
            input.forceActiveFocus();
        }
        Component.onDestruction: ScreenKeyboard.covers -= 1
        anchors { top: true; bottom: true; left: true; right: true }
        margins.bottom: ScreenKeyboard.coveredHeight
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
        PanelRegion { id: blurred; panel: panel }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "shell-disk"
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
                component Label: Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: Theme.mutedText
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                }
                Row {
                    spacing: 8
                    Glyph { name: "lock" }
                    Text { text: Disks.nameOf(Disks.asking); color: Theme.text; font { family: Theme.fontFamily; pixelSize: 15 } }
                }
                Label { text: Translations.t.disks.unlockAbout }
                Rectangle {
                    width: parent.width
                    height: 34
                    radius: Theme.radius
                    color: Theme.surface
                    border { width: 1; color: Disks.isWrong && !root.isChecking ? Theme.warning : Theme.highlight }
                    TextInput {
                        id: input
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: TextInput.AlignVCenter
                        focus: true
                        clip: true
                        readOnly: root.isChecking
                        echoMode: TextInput.Password
                        color: Theme.text
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                        Keys.onEscapePressed: root.cancel()
                        onAccepted: root.submit()
                        Text {
                            visible: input.text === ""
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: root.isChecking ? Translations.t.checking : Translations.t.password
                            color: Theme.mutedText
                            font: input.font
                        }
                    }
                }
                Label { visible: Disks.isWrong && !root.isChecking; text: Translations.t.wrongPassword; color: Theme.warning }
                Row {
                    anchors.right: parent.right
                    spacing: 4
                    ShellButton { text: Translations.t.cancel; onClicked: root.cancel() }
                    ShellButton {
                        text: Translations.t.disks.unlock
                        enabled: input.text !== "" && !root.isChecking
                        textColor: enabled ? Theme.accentText : Theme.mutedText
                        onClicked: root.submit()
                    }
                }
            }
        }
    }
}
