import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire

// Shows the volume, that of an application or the brightness for a moment when something changes them, such as the keys. Not over
// a slider that already shows them.
PanelWindow {
    id: root
    property bool launcherOpen: false
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio ?? null
    // The application whose volume is shown; empty for the general one.
    property string appId: ""
    readonly property var app: appId ? AppSounds.find(appId) : null
    readonly property int volume: Math.round((audio?.volume ?? 0) * 100)
    readonly property bool isMuted: audio?.muted ?? false
    property bool isBrightness: false
    readonly property int level: isBrightness ? Math.round(Brightness.value * 100) : appId ? Math.round(AppSounds.volume(app) * 100) : volume
    readonly property bool isDimmed: !isBrightness && (appId ? AppSounds.isMuted(app) : isMuted)
    property bool shown: false

    // Another output, or the start, brings its own volume: nobody changed it.
    property bool isSettled: false
    onSinkChanged: { isSettled = false; settling.restart(); }
    Timer { id: settling; running: true; interval: 1000; onTriggered: root.isSettled = true }
    onVolumeChanged: showVolume()
    onIsMutedChanged: showVolume()
    function showVolume() {
        if (isSettled) {
            show(false, "");
        }
    }
    Connections {
        target: AppSounds
        function onStepped(id) { root.show(false, id); }
    }
    Connections {
        target: Brightness
        function onStepped() { root.show(true, ""); }
    }
    function show(brightness, app) {
        if (launcherOpen || Menus.open !== null) {
            return;
        }
        isBrightness = brightness;
        appId = app;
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
    WlrLayershell.namespace: "shell-level"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop && shown ? blurred : null
    PanelRegion { id: blurred; panel: panel }

    Rectangle {
        id: panel
        anchors.fill: parent
        radius: height / 2
        layer.enabled: Appearance.hasTextShadow
        layer.effect: TextShadow {}
        color: Theme.panel
        border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }

        Glyph {
            id: icon
            visible: root.app === null
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            size: 20
            name: root.isBrightness ? "sun" : Sound.volumeGlyph(root.audio)
            color: root.isDimmed ? Theme.mutedText : Theme.text
        }
        Image {
            visible: root.app !== null
            anchors.centerIn: icon
            width: 24
            height: 24
            sourceSize: Qt.size(48, 48)
            source: root.app?.icon ?? ""
            opacity: root.isDimmed ? 0.35 : 1
        }
        Text {
            visible: root.app !== null
            anchors { left: bar.left; right: bar.right; bottom: bar.top; bottomMargin: 4 }
            text: root.app?.name ?? ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.isDimmed ? Theme.mutedText : Theme.text
            font { family: Theme.fontFamily; pixelSize: 12 }
        }
        Rectangle {
            id: bar
            anchors { left: icon.right; leftMargin: 12; right: number.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            anchors.verticalCenterOffset: root.app !== null ? 9 : 0
            height: 6
            radius: 3
            color: Theme.raise(Theme.highlight, 1.2)
            Rectangle {
                width: parent.width * Math.min(1, root.level / 100)
                height: parent.height
                radius: 3
                color: root.isDimmed ? Theme.mutedText : Theme.accent
                Behavior on width { NumberAnimation { duration: 80 } }
            }
        }
        Text {
            id: number
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            width: 30
            horizontalAlignment: Text.AlignRight
            text: root.level
            color: root.isDimmed ? Theme.mutedText : Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.DemiBold }
        }
    }
    PanelBorder { anchors.fill: panel; radius: panel.radius; opacity: panel.opacity }
}
