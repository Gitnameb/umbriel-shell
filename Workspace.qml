import QtQuick
import Quickshell

// One workspace: its number and the icons of its windows.
Rectangle {
    id: root
    required property string modelData
    readonly property var info: Umbriel.workspaces.find(e => e.id === modelData) ?? {}
    // Only the ids, so that a title or position change does not rebuild the icons.
    readonly property var windows: Umbriel.order.filter(id => {
        const v = Umbriel.windows.find(w => w.id === id);
        return v && v.workspace === modelData && !v.scratchpad;
    })

    implicitWidth: Math.max(28, row.implicitWidth + 12)
    implicitHeight: 28
    radius: Theme.radius
    color: info.active || mouse.containsMouse ? Theme.highlight : "transparent"

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: Umbriel.action("workspace-switch", { workspace: root.info.index, output: root.info.output })
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 3
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: implicitWidth + (root.windows.length > 0 ? 3 : 0)
            text: root.info.name ?? ""
            color: root.info.active ? Theme.accent : root.info.occupied ? Theme.text : Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
        Repeater {
            model: ScriptModel { values: root.windows }
            Item {
                id: icon
                required property string modelData
                readonly property var windowInfo: Umbriel.windows.find(v => v.id === modelData) ?? {}
                readonly property string appId: windowInfo.app_id ?? ""
                readonly property var app: DesktopEntries.heuristicLookup(appId)
                width: 24
                height: 28

                Image {
                    id: picture
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    sourceSize: Qt.size(36, 36)
                    source: Quickshell.iconPath(icon.app?.icon ?? icon.appId, "application-x-executable")
                    opacity: icon.windowInfo.minimized ? 0.4 : 1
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
                    onClicked: event => {
                        if (event.button === Qt.RightButton) {
                            Menus.toggle(menu);
                        } else if (event.button === Qt.MiddleButton) {
                            Umbriel.action("window-close", { window: icon.modelData });
                        } else if (icon.windowInfo.active && icon.windowInfo.minimizable) {
                            Umbriel.action("window-minimize", { window: icon.modelData });
                        } else {
                            Umbriel.action("window-focus", { window: icon.modelData });
                        }
                    }
                }
                Tooltip {
                    anchorItem: icon
                    visible: area.containsMouse && !menu.visible
                    text: icon.windowInfo.title || icon.appId
                }
                WindowMenu {
                    id: menu
                    anchorItem: icon
                    windowInfo: icon.windowInfo
                    app: icon.app
                }
            }
        }
    }
}
