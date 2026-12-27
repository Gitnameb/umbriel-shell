import QtQuick

// Processor, graphics card and memory in one button. Its icon gives way to those of the parts that need attention.
ShellButton {
    id: root
    // Whether the bar is on screen.
    property bool shown: true
    readonly property var parts: [
        { part: Hardware.processor, glyph: "cpu", title: Translations.t.processor },
        { part: Hardware.graphics, glyph: "gpu", title: Translations.t.graphics }
    ].filter(p => p.part.available)
    readonly property real memoryUse: Hardware.memory[1] > 0 ? Hardware.memory[0] / Hardware.memory[1] : 0
    readonly property color memoryColor: Theme.memoryColor(memoryUse)
    readonly property var alerts: [...parts.map(p => ({ name: p.glyph, color: p.part.color })), { name: "memory", color: memoryColor }]
        .filter(alert => !Qt.colorEqual(alert.color, Theme.text))
    // The part whose details are in the menu.
    property var chosen: null

    function degrees(part) {
        return `${Math.round(part.temperature)} °C`;
    }
    function percent(fraction) {
        return `${Math.round(fraction * 100)}%`;
    }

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
    glyphs: alerts.length > 0 ? alerts : [{ name: "gauge", color: Theme.text }]
    active: menu.visible
    onClicked: Menus.toggle(menu)

    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: [...root.parts.map(p => `${p.title}: ${root.degrees(p.part)}`), `${Translations.t.memory}: ${root.percent(root.memoryUse)}`].join(" · ")
    }
    BarMenu {
        id: menu
        anchorItem: root
        onVisibleChanged: {
            Hardware.closeViewers += visible ? 1 : -1;
            if (visible) {
                root.chosen = null;
            }
        }
        PageHeader {
            width: 280
            title: root.chosen?.title ?? Translations.t.performance
            canGoBack: root.chosen !== null
            onBack: root.chosen = null
        }
        Repeater {
            model: root.chosen ? [] : root.parts
            StatRow {
                required property var modelData
                required property int index
                width: 280
                first: index === 0
                last: false
                hasPage: true
                label: modelData.title
                value: `${root.percent(modelData.part.load)} · ${root.degrees(modelData.part)}`
                valueColor: modelData.part.color
                fraction: modelData.part.load
                onClicked: root.chosen = modelData
            }
        }
        StatRow {
            visible: root.chosen === null
            width: 280
            first: root.parts.length === 0
            label: Translations.t.memory
            value: `${Translations.size(Hardware.memory[0])} / ${Translations.size(Hardware.memory[1])}`
            valueColor: root.memoryColor
            fraction: root.memoryUse
        }
        PartDetails { visible: root.chosen !== null; width: 280; part: root.chosen?.part ?? Hardware.processor }
    }
}
