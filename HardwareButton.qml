import QtQuick

// Processor, graphics card, memory and network speed in one button. The icons take the color of their temperature, and the memory is only there
// when it is filling up.
ShellButton {
    id: root
    // Whether the bar can be seen: nothing is measured for nobody.
    property bool shown: true
    readonly property var parts: [
        { part: Hardware.processor, glyph: "cpu", title: Translations.t.processor },
        { part: Hardware.graphics, glyph: "gpu", title: Translations.t.graphics }
    ].filter(p => p.part.available)
    readonly property real memoryUse: Hardware.memory[1] > 0 ? Hardware.memory[0] / Hardware.memory[1] : 0
    readonly property color memoryColor: Theme.memoryColor(memoryUse)
    readonly property var icons: [...parts.map(p => ({ name: p.glyph, color: p.part.color })),
        ...(Qt.colorEqual(memoryColor, Theme.text) ? [] : [{ name: "memory", color: memoryColor }])]
    readonly property bool hasTraffic: Traffic.interfaces.length > 0
    readonly property string traffic: `↓ ${Translations.speed(Traffic.received).join(" ")}  ↑ ${Translations.speed(Traffic.sent).join(" ")}`
    readonly property bool measuresTraffic: hasTraffic && (shown && Settings.showTraffic || menu.visible)
    onMeasuresTrafficChanged: Traffic.viewers += measuresTraffic ? 1 : -1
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
        if (measuresTraffic) {
            Traffic.viewers -= 1;
        }
    }
    glyphs: icons.length > 0 ? icons : [{ name: "gauge", color: Theme.text }]
    lines: hasTraffic && Settings.showTraffic ? Translations.speed(Traffic.received + Traffic.sent) : []
    active: menu.visible
    isSplit: true
    grows: true
    property string shownPart: ""
    activePart: chosen?.glyph ?? (shownPart === "cpu" || shownPart === "gpu" ? "" : shownPart)
    // The processor and the graphics card have their own page, and the rest is in the first one.
    onPartClicked: name => {
        Menus.togglePart(menu, shownPart === name);
        shownPart = name;
        chosen = parts.find(p => p.glyph === name) ?? null;
    }

    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: {
            const part = root.parts.find(p => p.glyph === root.partUnder?.name);
            return part ? `${part.title}: ${root.degrees(part.part)}` : root.partUnder?.name === "lines" ? root.traffic : `${Translations.t.memory}: ${root.percent(root.memoryUse)}`;
        }
    }
    BarMenu {
        id: menu
        anchorItem: root
        onVisibleChanged: {
            Hardware.closeViewers += visible ? 1 : -1;
            if (!visible) {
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
            last: !root.hasTraffic
            label: Translations.t.memory
            value: `${Translations.size(Hardware.memory[0])} / ${Translations.size(Hardware.memory[1])}`
            valueColor: root.memoryColor
            fraction: root.memoryUse
        }
        StatRow {
            visible: root.chosen === null && root.hasTraffic
            width: 280
            first: false
            label: Translations.t.networkTraffic
            value: root.traffic
        }
        PowerModes { visible: root.chosen === null; width: 280 }
        PartDetails { visible: root.chosen !== null; width: 280; part: root.chosen?.part ?? Hardware.processor }
    }
}
