import QtQuick

// Only there while something is plugged in.
ShellButton {
    id: root
    readonly property var texts: Translations.t.disks
    visible: Disks.external.length > 0
    glyph: Disks.external.some(d => d.isStick) ? "usb" : "disk"
    active: menu.visible
    onClicked: {
        Disks.refresh();
        Menus.toggle(menu);
    }
    onVisibleChanged: {
        if (!visible) {
            menu.visible = false;
        }
    }
    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: Disks.external.map(d => Disks.nameOf(d)).join(", ")
    }
    BarMenu {
        id: menu
        anchorItem: root
        PageHeader { width: 340; title: root.texts.name }
        Repeater {
            model: Disks.external.length
            DiskRow {
                required property int index
                width: 340
                disk: Disks.external[index] ?? Disks.external[0]
                first: index === 0
                last: index === Disks.external.length - 1
            }
        }
        // Those with several parts open, all at once.
        Repeater {
            model: Disks.drives.filter(v => v.isExternal && Disks.external.filter(d => d.drive === v.id && d.path !== "").length > 1)
            ListRow {
                required property var modelData
                width: 340
                glyph: "eject"
                title: root.texts.ejectAll.arg(Disks.driveName(modelData))
                onClicked: Disks.ejectDrive(modelData)
            }
        }
    }
}
