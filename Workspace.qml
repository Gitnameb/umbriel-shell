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
    // Only the ids, so that a title or position change does not rebuild the icons.
    readonly property var windows: Umbriel.order.filter(id => {
        const v = Umbriel.windows.find(w => w.id === id);
        return v && v.workspace === modelData && !v.scratchpad;
    })
    // First the pinned applications, each with its windows, or "pin:" and its id without them; then the other windows.
    readonly property var pins: PinnedApps.of(info)
    readonly property var icons: {
        const owners = windows.map(id => PinnedApps.idOf(Umbriel.windows.find(w => w.id === id)));
        const pinned = pins.map(p => {
            const theirs = windows.filter((id, i) => owners[i] === p.id);
            return theirs.length > 0 ? theirs : [`pin:${p.id}`];
        });
        return [].concat(...pinned, windows.filter((id, i) => !pins.some(p => p.id === owners[i])));
    }
    readonly property bool showsWindows: (info.active ?? false) && icons.length > 0
    // The applications of its windows, for when they are not on sight.
    readonly property var apps: showsWindows ? [] : windows.map(id => Umbriel.windows.find(w => w.id === id)?.app_id ?? "")
        .map(id => ({ id, app: Apps.ofWindow(id) }))

    implicitWidth: Math.max(28, row.implicitWidth + 12)
    implicitHeight: 28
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
            color: root.info.active ? Theme.accent : root.info.occupied ? Theme.text : Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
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
                readonly property var app: isClosed ? PinnedApps.entry(modelData.slice(4)) : Apps.ofWindow(appId)
                readonly property var pin: isClosed || !windowInfo.parent ? root.pins.find(p => p.id === app?.id) ?? null : null
                // It was asked to open: it blinks until its window comes.
                property bool isOpening: false
                Timer { interval: 10000; running: icon.isOpening; onTriggered: icon.isOpening = false }
                z: area.isDragging ? 1 : 0
                // What it is playing, if anything: the wheel moves its volume.
                readonly property var sound: AppSounds.ofWindow(windowInfo)
                width: 24
                height: 28

                Image {
                    id: picture
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: area.isDragging ? area.shift : 0
                    width: 18
                    height: 18
                    sourceSize: Qt.size(36, 36)
                    source: Quickshell.iconPath(icon.app?.icon ?? icon.appId, "application-x-executable")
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
                    // Pinned ones change places by dragging.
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
                        if (pressedButtons & Qt.LeftButton && icon.pin && Math.abs(shift) > 10) {
                            isDragging = true;
                        }
                    }
                    onReleased: {
                        const steps = Math.round(shift / (icon.width + row.spacing));
                        wasDragged = isDragging;
                        isDragging = false;
                        if (wasDragged && steps !== 0) {
                            PinnedApps.move(icon.pin.id, steps);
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
                    text: icon.isClosed ? icon.app?.name ?? "" : icon.windowInfo.title || icon.appId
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
