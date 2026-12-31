import QtQuick

// Choice of resolution, or of refresh rate for the resolution in use.
Column {
    id: root
    property bool isRate: false
    readonly property var modes: isRate ? Screens.rates : Screens.resolutions
    spacing: 2

    Repeater {
        model: root.modes
        ListRow {
            required property var modelData
            required property int index
            width: root.width
            first: index === 0
            last: index === root.modes.length - 1
            title: root.isRate ? Screens.rateText(modelData) : Screens.sizeText(modelData)
            status: modelData.preferred ? Translations.t.recommended : ""
            endText: root.isRate ? "" : Screens.ratioText(modelData)
            endTextColor: Theme.mutedText
            keepsCheck: true
            active: Screens.mode !== null && (root.isRate ? modelData.current : Screens.sameSize(modelData, Screens.mode))
            endGlyph: active ? "check" : ""
            onClicked: root.isRate ? Screens.setMode(modelData) : Screens.setResolution(modelData)
        }
    }
}
