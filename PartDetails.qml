import QtQuick

// Measures of the processor or the graphics card.
Column {
    id: root
    required property var part
    readonly property bool hasMemory: part.memoryTotal > 0
    readonly property bool hasFan: part.fan > 0

    spacing: 2
    StatRow {
        width: root.width
        last: false
        label: Translations.t.temperature
        value: `${Math.round(root.part.temperature)} °C`
        valueColor: root.part.color
        fraction: root.part.heat
    }
    // A click starts it again.
    StatRow {
        readonly property var peak: root.part.peak
        readonly property date time: new Date(peak?.time ?? 0)
        visible: peak !== null
        width: root.width
        first: false
        last: false
        label: Translations.t.highest
        value: peak ? `${Math.round(peak.temperature)} °C · ${Qt.formatDateTime(time, time.toDateString() === new Date().toDateString() ? "HH:mm" : "ddd HH:mm")}` : ""
        valueColor: peak ? Theme.heatColor(peak.temperature / root.part.limit) : Theme.text
        hasPage: true
        endGlyph: "restart"
        onClicked: Hardware.setPeak(root.part)
    }
    StatRow {
        width: root.width
        first: false
        last: !root.hasMemory && !root.hasFan
        label: Translations.t.load
        value: `${Math.round(root.part.load * 100)}%`
        fraction: root.part.load
    }
    StatRow {
        visible: root.hasMemory
        width: root.width
        first: false
        last: !root.hasFan
        label: Translations.t.memory
        value: `${Translations.size(root.part.memoryUsed)} / ${Translations.size(root.part.memoryTotal)}`
        fraction: root.part.memoryUsed / root.part.memoryTotal
    }
    StatRow {
        visible: root.hasFan
        width: root.width
        first: false
        label: Translations.t.fan
        value: `${Math.round(root.part.fan)} rpm`
    }
}
