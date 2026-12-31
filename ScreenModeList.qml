import QtQuick

// Choice of resolution, or of refresh rate for the resolution in use. Others can be typed, which the screen may take without announcing them.
Column {
    id: root
    property bool isRate: false
    readonly property var modes: isRate ? Screens.rates : Screens.resolutions
    spacing: 2
    onVisibleChanged: Screens.refused = ""

    Repeater {
        model: root.modes
        ListRow {
            required property var modelData
            required property int index
            width: root.width
            first: index === 0
            last: root.isRate && index === root.modes.length - 1
            title: root.isRate ? Screens.rateText(modelData) : Screens.sizeText(modelData)
            status: modelData.preferred ? Translations.t.recommended : ""
            endText: root.isRate ? "" : Screens.ratioText(modelData)
            endTextColor: Theme.mutedText
            active: Screens.mode !== null && (root.isRate ? modelData.current : Screens.sameSize(modelData, Screens.mode))
            fills: true
            hasOptions: !!modelData.own
            optionsGlyph: "close"
            optionsFirst: true
            onOptionsRequested: Screens.removeMode(modelData)
            onClicked: root.isRate ? Screens.setMode(modelData) : Screens.setResolution(modelData)
        }
    }
    EditRow {
        visible: !root.isRate
        width: parent.width
        first: false
        label: Translations.t.addResolution
        placeholder: "1920 × 864 @ 60"
        pattern: ({ test: text => Screens.canAdd(text) })
        onEdited: text => Screens.addMode(text)
    }
    Hint {
        visible: !root.isRate
        width: parent.width
        height: implicitHeight + 16
        color: Screens.refused !== "" ? Theme.warning : Theme.mutedText
        text: Screens.refused !== "" ? Translations.t.resolutionRefused.arg(Screens.refused) : Translations.t.addResolutionAbout
    }
}
