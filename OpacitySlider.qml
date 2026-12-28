import QtQuick

// Slider for the opacity of some windows, which stops while they can still be read.
QuickSlider {
    id: root
    property real opacityValue: 1
    readonly property real least: 0.3
    signal chosen(real newOpacity)

    glyph: "transparency"
    title: Translations.t.opacity
    value: (opacityValue - least) / (1 - least)
    stepSize: 0.05 / (1 - least)
    valueText: `${Math.round(opacityValue * 100)}%`
    onMoved: newValue => root.chosen(Math.round((least + newValue * (1 - least)) * 20) / 20)
}
