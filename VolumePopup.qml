import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire

// Shows the volume for a moment when something changes it, such as the keys. Not over a slider that already shows it.
PanelWindow {
    id: root
    property bool launcherOpen: false
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio ?? null
    readonly property int level: Math.round((audio?.volume ?? 0) * 100)
    readonly property bool isMuted: audio?.muted ?? false
    property bool shown: false

    // Another output, or the start, brings its own volume: nobody changed it.
    property bool isSettled: false
    onSinkChanged: { isSettled = false; settling.restart(); }
    Timer { id: settling; running: true; interval: 1000; onTriggered: root.isSettled = true }
    onLevelChanged: show()
    onIsMutedChanged: show()
    function show() {
        if (!isSettled || launcherOpen || Menus.open !== null) {
            return;
        }
        if (!visible) {
            screen = Quickshell.screens.find(s => s.name === Umbriel.focusedOutput) ?? Quickshell.screens[0];
        }
        shown = true;
        hiding.restart();
    }
    Timer { id: hiding; interval: 1400; onTriggered: root.shown = false }
    PwObjectTracker { objects: [root.sink] }

    // It leaves after fading out.
    visible: shown || panel.opacity > 0
    anchors.bottom: true
    margins.bottom: 24 + Math.max(ScreenKeyboard.coveredHeight, Settings.barIsOnTop ? 0 : Theme.barHeight)
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 260
    implicitHeight: 48
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-volume"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop && shown ? blurred : null
    Region { id: blurred; item: panel; radius: panel.radius }

    Rectangle {
        id: panel
        anchors.fill: parent
        radius: height / 2
        color: Theme.panel
        border { width: 1; color: Theme.panelBorder }
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }

        Glyph {
            id: icon
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            size: 20
            name: Sound.volumeGlyph(root.audio)
            color: root.isMuted ? Theme.mutedText : Theme.text
        }
        Rectangle {
            anchors { left: icon.right; leftMargin: 12; right: number.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            height: 6
            radius: 3
            color: Qt.lighter(Theme.highlight, 1.2)
            Rectangle {
                width: parent.width * Math.min(1, root.level / 100)
                height: parent.height
                radius: 3
                color: root.isMuted ? Theme.mutedText : Theme.accent
                Behavior on width { NumberAnimation { duration: 80 } }
            }
        }
        Text {
            id: number
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            width: 30
            horizontalAlignment: Text.AlignRight
            text: root.level
            color: root.isMuted ? Theme.mutedText : Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.DemiBold }
        }
    }
}
