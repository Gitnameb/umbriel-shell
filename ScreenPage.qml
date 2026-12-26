import QtQuick
import Quickshell

// Scale, resolution and refresh rate of a screen.
Column {
    id: root
    signal pageRequested(string page)
    spacing: 8

    Column {
        visible: Screens.all.length > 1
        width: parent.width
        spacing: 2
        Repeater {
            model: ScriptModel { values: Screens.all; objectProp: "name" }
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === Screens.all.length - 1
                glyph: "computer"
                title: modelData.model || modelData.name
                status: modelData.name
                active: Screens.current === modelData
                endGlyph: active ? "check" : ""
                onClicked: Screens.chosenName = modelData.name
            }
        }
    }
    Column {
        visible: Screens.mode !== null
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            title: Translations.t.resolution
            status: Screens.mode ? Screens.sizeText(Screens.mode) : ""
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("resolution")
        }
        ListRow {
            width: parent.width
            first: false
            title: Translations.t.refreshRate
            status: Screens.mode ? Screens.rateText(Screens.mode) : ""
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("refreshRate")
        }
    }
    Column {
        visible: Screens.mode !== null
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.scale }
        Repeater {
            model: Screens.scales
            ListRow {
                required property real modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === Screens.scales.length - 1
                title: `${Math.round(modelData * 100)} %`
                status: Screens.mode ? Translations.t.roomFor.arg(Screens.sizeText(Screens.mode, modelData)) : ""
                active: Math.abs(modelData - (Screens.current?.scale ?? 1)) < 0.01
                endGlyph: active ? "check" : ""
                onClicked: Screens.setScale(modelData)
            }
        }
    }
}
