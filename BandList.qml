import QtQuick

// Bands to choose from, and what choosing means.
Column {
    id: root
    // Each one is { band, status }.
    property var bands: []
    property string choice: ""
    property string message: ""
    property bool isWarning: false
    signal chosen(string band)

    spacing: 10

    Column {
        width: parent.width
        spacing: 2
        Repeater {
            model: root.bands
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === root.bands.length - 1
                title: WifiBand.label(modelData.band)
                status: modelData.status
                active: root.choice === modelData.band
                endGlyph: active ? "check" : ""
                onClicked: root.chosen(modelData.band)
            }
        }
    }
    Hint {
        width: parent.width
        height: implicitHeight + 8
        color: root.isWarning ? Theme.warning : Theme.mutedText
        text: root.message
    }
}
