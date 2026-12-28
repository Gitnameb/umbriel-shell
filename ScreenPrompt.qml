import QtQuick
import Quickshell
import Quickshell.Wayland

// Asks whether to keep a change of the screen. Its own window, so that it can be seen whatever happens to the launcher.
PanelWindow {
    id: root
    visible: Screens.trial !== null
    onVisibleChanged: {
        if (visible) {
            // The safe one, for whoever presses keys without seeing anything.
            revertButton.forceActiveFocus();
        }
    }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    PanelRegion { id: blurred; panel: panel }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "shell-screen-prompt"

    // Clicks outside do nothing, not to answer by accident.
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
        Keys.onEscapePressed: Screens.revert()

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
                Glyph { name: "computer" }
                Text {
                    text: Translations.t.keepChanges
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: 15 }
                }
            }
            Text {
                width: parent.width
                text: Translations.t.goesBackIn.arg(Screens.secondsLeft)
                color: Theme.mutedText
                wrapMode: Text.Wrap
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            Row {
                anchors.right: parent.right
                spacing: 4
                ShellButton { id: revertButton; focusable: true; text: Translations.t.goBack; onClicked: Screens.revert() }
                ShellButton { focusable: true; text: Translations.t.keep; textColor: Theme.accent; onClicked: Screens.keep() }
            }
        }
    }
}
