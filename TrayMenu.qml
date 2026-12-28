import QtQuick
import QtQuick.Effects
import Quickshell

// Menu of a program in the tray. The program gives the options, and they are drawn like those of any other menu here. A submenu
// takes the place of the menu, with a way back.
BarMenu {
    id: root
    // Of the tray item: see SystemTrayItem.menu.
    required property var handle
    // Programs may only fill their menus when asked, so it is only read to open it.
    property bool isRead: false
    // Submenus open, from the first one to the current one.
    property var path: []
    readonly property var submenu: path[path.length - 1] ?? null
    readonly property var entries: {
        const all = (levels.instances.find(l => l.modelData === submenu)?.opener ?? opener).children.values;
        // Separators only between options.
        return all.filter((entry, i) => !entry.isSeparator || i > 0 && !all[i - 1].isSeparator && all.slice(i).some(e => !e.isSeparator));
    }
    readonly property bool hasIcons: entries.some(e => e.icon !== "")
    readonly property int contentWidth: 250
    // Known before the options are drawn: otherwise it would show almost empty for a moment, and grow to the other side.
    readonly property int listHeight: entries.reduce((sum, entry) => sum + heightOf(entry) + 2, -2)
    readonly property int shownHeight: Math.min(listHeight, (screen?.height ?? 720) - 120)
    implicitWidth: contentWidth + 12
    implicitHeight: shownHeight + (submenu ? 30 : 0) + 12
    function heightOf(entry) {
        return entry.isSeparator ? 7 : 28;
    }

    function toggle() {
        isRead = true;
        if (entries.length > 0 || Menus.justClosed === root) {
            open();
        } else {
            waiting.start();
        }
    }
    function open() {
        Menus.toggle(root);
        isRead = visible;
    }
    onEntriesChanged: {
        // Once its size follows.
        if (waiting.running && entries.length > 0) {
            waiting.stop();
            Qt.callLater(open);
        }
    }
    onVisibleChanged: {
        if (!visible) {
            path = [];
            isRead = false;
        }
    }
    // A program that does not answer has no menu to show.
    Timer { id: waiting; interval: 1500; onTriggered: root.isRead = false }
    // The ones that led to a submenu stay open too: the submenu goes away with them.
    QsMenuOpener { id: opener; menu: root.isRead ? root.handle : null }
    Variants {
        id: levels
        model: root.path
        Scope {
            id: level
            required property var modelData
            readonly property QsMenuOpener opener: QsMenuOpener { menu: level.modelData }
        }
    }

    ShellButton {
        visible: root.submenu !== null
        width: root.contentWidth
        maxWidth: root.contentWidth
        glyph: "chevron-left"
        text: root.submenu?.text ?? ""
        textColor: Theme.mutedText
        onClicked: root.path = root.path.slice(0, -1)
    }
    Flickable {
        id: scroller
        width: root.contentWidth
        height: root.shownHeight
        contentHeight: root.listHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        SmoothWheel { list: scroller }

        Column {
            id: list
            spacing: 2
            Repeater {
                model: root.entries
                Item {
                    id: option
                    required property var modelData
                    readonly property bool isSwitch: modelData.buttonType === QsMenuButtonType.CheckBox
                    readonly property bool isChecked: modelData.checkState !== Qt.Unchecked
                    width: root.contentWidth
                    height: root.heightOf(modelData)

                    Rectangle { visible: option.modelData.isSeparator; y: 3; width: parent.width; height: 1; color: Theme.highlight }
                    Rectangle {
                        visible: !option.modelData.isSeparator
                        anchors.fill: parent
                        radius: Theme.radius
                        color: mouse.containsMouse ? Theme.highlight : "transparent"
                        opacity: option.modelData.enabled ? 1 : 0.45

                        Image {
                            // These have a single color, made for either light or dark backgrounds.
                            readonly property bool isSymbolic: option.modelData.icon.includes("-symbolic")
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16
                            height: 16
                            sourceSize: Qt.size(32, 32)
                            source: option.modelData.icon
                            layer.enabled: isSymbolic
                            layer.effect: MultiEffect { brightness: 1; colorization: 1; colorizationColor: Theme.text }
                        }
                        Text {
                            anchors {
                                left: parent.left; leftMargin: root.hasIcons ? 33 : 8; verticalCenter: parent.verticalCenter
                                right: end.left; rightMargin: 8
                            }
                            text: option.modelData.text
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: Theme.text
                            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                        }
                        Item {
                            id: end
                            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            width: option.isSwitch ? 36 : arrow.visible ? 16 : 0
                            height: 20
                            ToggleSwitch { visible: option.isSwitch; checked: option.isChecked; activeFocusOnTab: false }
                            Glyph {
                                id: arrow
                                visible: option.modelData.hasChildren || !option.isSwitch && option.isChecked
                                anchors.centerIn: parent
                                size: 16
                                name: option.modelData.hasChildren ? "chevron-right" : "check"
                                color: Theme.mutedText
                            }
                        }
                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            enabled: option.modelData.enabled
                            hoverEnabled: true
                            onClicked: {
                                if (option.modelData.hasChildren) {
                                    root.path = root.path.concat(option.modelData);
                                } else {
                                    option.modelData.triggered();
                                    root.visible = false;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
