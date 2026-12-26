import QtQuick

// Processor or graphics card: the icon takes a color when it gets too hot.
ShellButton {
    id: root
    required property var part
    property string title: ""
    // Whether the bar is on screen.
    property bool shown: true
    readonly property string degrees: `${Math.round(part.temperature)} °C`

    onShownChanged: Hardware.viewers += shown ? 1 : -1
    Component.onCompleted: {
        if (shown) {
            Hardware.viewers += 1;
        }
    }
    Component.onDestruction: {
        if (shown) {
            Hardware.viewers -= 1;
        }
    }
    visible: part.available
    textColor: part.color
    active: menu.visible
    onClicked: Menus.toggle(menu)

    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: `${root.title}: ${root.degrees}`
    }
    BarMenu {
        id: menu
        anchorItem: root
        onVisibleChanged: Hardware.closeViewers += visible ? 1 : -1
        PageHeader { width: 260; title: root.title }
        StatRow {
            width: 260
            last: false
            label: Translations.t.temperature
            value: root.degrees
            valueColor: root.part.color
            fraction: root.part.temperature / root.part.limit
        }
        StatRow {
            width: 260
            first: false
            last: root.part.memoryTotal <= 0 && root.part.fan <= 0
            label: Translations.t.load
            value: `${Math.round(root.part.load * 100)}%`
            fraction: root.part.load
        }
        StatRow {
            visible: root.part.memoryTotal > 0
            width: 260
            first: false
            last: root.part.fan <= 0
            label: Translations.t.memory
            value: `${Translations.size(root.part.memoryUsed)} / ${Translations.size(root.part.memoryTotal)}`
            fraction: root.part.memoryUsed / root.part.memoryTotal
        }
        StatRow {
            visible: root.part.fan > 0
            width: 260
            first: false
            label: Translations.t.fan
            value: `${Math.round(root.part.fan)} rpm`
        }
    }
}
