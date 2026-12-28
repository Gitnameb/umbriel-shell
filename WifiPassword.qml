import QtQuick
import Quickshell
import Quickshell.Wayland

// Asks for a network password. It is a separate window, not part of the menu, so that it holds the whole keyboard and
// nothing typed here can end up in another application.
PanelWindow {
    id: root
    property var network: null
    property bool failed: false
    signal accepted(var network, string password)

    function ask(newNetwork, error) {
        input.text = "";
        failed = error;
        network = newNetwork;
    }

    visible: network !== null
    onVisibleChanged: ScreenKeyboard.covers += visible ? 1 : -1
    anchors { top: true; bottom: true; left: true; right: true }
    // Above the on-screen keyboard, to type with it.
    margins.bottom: ScreenKeyboard.coveredHeight
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    PanelRegion { id: blurred; panel: panel }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "shell-wifi-password"

    MouseArea { anchors.fill: parent; onClicked: root.network = null }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: 360
        height: content.implicitHeight + 36
        radius: Theme.radius + 4
        color: Theme.panel
        border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
        PanelBorder { z: 1; radius: parent.radius }
        MouseArea { anchors.fill: parent }

        Column {
            id: content
            layer.enabled: Appearance.opacity < Appearance.faint
            layer.effect: TextShadow {}
            x: 18
            y: 18
            width: parent.width - 36
            spacing: 12
            Row {
                spacing: 8
                Glyph { name: "wifi-3" }
                Text {
                    width: content.width - 26
                    text: root.network?.name ?? ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: 15 }
                }
            }
            Rectangle {
                width: parent.width
                height: 34
                radius: Theme.radius
                color: Theme.surface
                border { width: 1; color: root.failed ? Theme.warning : Theme.highlight }
                TextInput {
                    id: input
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    verticalAlignment: TextInput.AlignVCenter
                    focus: true
                    clip: true
                    echoMode: TextInput.Password
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                    Keys.onEscapePressed: root.network = null
                    // WPA passwords have at least 8 characters.
                    onAccepted: {
                        if (text.length >= 8) {
                            const network = root.network;
                            root.network = null;
                            root.accepted(network, text);
                            text = "";
                        }
                    }
                    Text {
                        visible: input.text === ""
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: Translations.t.password
                        color: Theme.mutedText
                        font: input.font
                    }
                }
            }
            Text {
                visible: root.failed
                text: Translations.t.connectionFailed
                color: Theme.warning
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            Row {
                anchors.right: parent.right
                spacing: 4
                ShellButton { text: Translations.t.cancel; onClicked: root.network = null }
                ShellButton {
                    text: Translations.t.connect
                    enabled: input.text.length >= 8
                    textColor: enabled ? Theme.accent : Theme.mutedText
                    onClicked: input.accepted()
                }
            }
        }
    }
}
