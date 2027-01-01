import QtQuick
import Quickshell

// One workspace: the icons of its windows if it is the one on screen, and otherwise its number. Without windows it is always the
// number.
Rectangle {
    id: root
    required property string modelData
    // It took to a window or to the workspace.
    signal used()
    readonly property var info: Umbriel.workspaces.find(e => e.id === modelData) ?? {}
    // Only the ids, so that a title or position change does not rebuild the icons. A pinned application without windows is "pin:" and its id.
    readonly property var icons: PinnedApps.icons(info)
    readonly property var windows: icons.filter(id => !id.startsWith("pin:"))
    readonly property bool showsWindows: (info.active ?? false) && icons.length > 0
    // The applications of its windows, for when they are not on sight.
    readonly property var apps: showsWindows ? [] : windows.map(id => Umbriel.windows.find(w => w.id === id)?.app_id ?? "")
        .map(id => ({ id, app: Apps.ofWindow(id) }))

    // The one on screen stands out: as tall as the launcher button and the clock, with room for larger icons.
    readonly property int size: info.active || mouse.containsMouse ? 34 : 28
    readonly property int iconSize: 22
    // Not wider while it is only pointed at, or the rest would move aside.
    implicitWidth: Math.max(info.active ? 34 : 28, row.implicitWidth + 10)
    implicitHeight: size
    Behavior on implicitHeight { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    radius: Theme.radius
    color: info.active || mouse.containsMouse ? Theme.highlight : "transparent"

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            Umbriel.action("workspace-switch", { workspace: root.info.index, output: root.info.output });
            root.used();
        }
    }
    Tooltip {
        anchorItem: root
        visible: mouse.containsMouse && (text !== "" || shortcut !== "")
        shortcut: root.info.active ? "" : Shortcuts.of(`workspace-switch --index ${root.info.index}`)
        text: root.apps.map(a => a.app?.name ?? a.id).filter((name, i, all) => all.indexOf(name) === i).join(" · ")
    }
    NotificationDot {
        visible: root.apps.some(a => Notifications.unseenApps.includes(a.app?.id))
        anchors { top: parent.top; right: parent.right; topMargin: 2 }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 3
        Text {
            visible: !root.showsWindows
            anchors.verticalCenter: parent.verticalCenter
            text: root.info.name ?? ""
            color: root.info.active ? Theme.accentText : root.info.occupied ? Theme.text : Theme.mutedText
            scale: mouse.containsMouse && !root.info.active ? 1.15 : 1
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize + (root.info.active ? 3 : 0); weight: root.info.active ? Font.DemiBold : Font.Normal }
        }
        Repeater {
            model: ScriptModel { values: root.showsWindows ? root.icons : [] }
            Item {
                id: icon
                required property string modelData
                readonly property var windowInfo: Umbriel.windows.find(v => v.id === modelData) ?? {}
                readonly property string appId: windowInfo.app_id ?? ""
                // A pinned one without windows.
                readonly property bool isClosed: modelData.startsWith("pin:")
                readonly property var pin: isClosed ? PinnedApps.find(modelData.slice(4)) : PinnedApps.ofWindow(windowInfo)
                readonly property var app: isClosed ? PinnedApps.entry(pin?.id) : Apps.ofWindow(appId)
                // It was asked to open: it blinks until its window comes.
                property bool isOpening: false
                Timer { interval: 10000; running: icon.isOpening; onTriggered: icon.isOpening = false }
                z: area.isDragging ? 1 : 0
                // What it is playing, if anything: the wheel moves its volume.
                readonly property var sound: AppSounds.ofWindow(windowInfo)
                width: root.iconSize + 6
                height: root.size

                Image {
                    id: picture
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: area.isDragging ? area.shift : 0
                    width: root.iconSize
                    height: root.iconSize
                    sourceSize: Qt.size(2 * root.iconSize, 2 * root.iconSize)
                    source: Icons.ofWindow(icon.app, icon.appId)
                    opacity: icon.windowInfo.minimized || icon.isClosed ? 0.4 : 1
                    SequentialAnimation on opacity {
                        running: icon.isOpening
                        loops: Animation.Infinite
                        NumberAnimation { to: 1; duration: 550; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.4; duration: 550; easing.type: Easing.InOutSine }
                    }
                }
                NotificationDot {
                    visible: Notifications.unseenApps.includes(icon.app?.id)
                    anchors { top: picture.top; right: picture.right; margins: -3 }
                }
                Rectangle {
                    visible: icon.windowInfo.active ?? false
                    anchors { bottom: parent.bottom; bottomMargin: 1; horizontalCenter: parent.horizontalCenter }
                    width: 14
                    height: 2
                    radius: 1
                    color: Theme.accent
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    // Pinned ones change places by dragging, except for the tiled ones, which are where their window is.
                    readonly property bool canDrag: icon.pin !== null && (icon.isClosed || PinnedApps.isMovable(icon.pin, icon.windowInfo))
                    property bool isDragging: false
                    property bool wasDragged: false
                    property real start: 0
                    property real shift: 0
                    onPressed: event => {
                        start = event.x;
                        wasDragged = false;
                    }
                    onPositionChanged: event => {
                        shift = event.x - start;
                        if (pressedButtons & Qt.LeftButton && canDrag && Math.abs(shift) > 10) {
                            isDragging = true;
                        }
                    }
                    onReleased: {
                        const steps = Math.round(shift / (icon.width + row.spacing));
                        wasDragged = isDragging;
                        isDragging = false;
                        if (wasDragged && steps !== 0) {
                            PinnedApps.move(icon.pin.key, root.info, steps);
                        }
                    }
                    onCanceled: isDragging = false
                    onClicked: event => {
                        if (wasDragged) {
                            return;
                        }
                        if (event.button === Qt.RightButton) {
                            Menus.toggle(menu);
                        } else if (icon.isClosed) {
                            icon.isOpening = PinnedApps.windowOf(icon.pin) === null;
                            PinnedApps.open(icon.pin);
                            root.used();
                        } else if (event.button === Qt.MiddleButton) {
                            Umbriel.action("window-close", { window: icon.modelData });
                        } else if (icon.windowInfo.active && icon.windowInfo.minimizable) {
                            Umbriel.action("window-minimize", { window: icon.modelData });
                            root.used();
                        } else {
                            Umbriel.action("window-focus", { window: icon.modelData });
                            root.used();
                        }
                    }
                    onWheel: event => {
                        if (icon.sound && event.angleDelta.y !== 0) {
                            AppSounds.step(icon.sound, event.angleDelta.y > 0 ? 1 : -1);
                        }
                    }
                }
                Tooltip {
                    anchorItem: icon
                    visible: area.containsMouse && !menu.visible
                    text: icon.isClosed ? icon.app?.name ?? "" : Umbriel.titles[icon.modelData] || icon.appId
                    detail: !icon.sound ? "" : AppSounds.isMuted(icon.sound) ? Translations.t.muted
                        : `${Translations.t.volume}: ${Math.round(AppSounds.volume(icon.sound) * 100)}%`
                }
                WindowMenu {
                    id: menu
                    anchorItem: icon
                    windowInfo: icon.windowInfo
                    pin: icon.isClosed ? icon.pin : null
                    app: icon.app
                    onChosen: root.used()
                }
            }
        }
    }
}
