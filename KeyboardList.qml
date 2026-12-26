import QtQuick
import Quickshell

// The chosen keyboard layouts: a click uses one.
Column {
    id: root
    spacing: 2

    Repeater {
        model: ScriptModel { values: Keyboard.chosen }
        ListRow {
            required property string modelData
            required property int index
            width: root.width
            first: index === 0
            last: index === Keyboard.chosen.length - 1
            glyph: "keyboard"
            title: Keyboard.name(modelData)
            active: modelData === Keyboard.current
            endGlyph: active ? "check" : ""
            optionsGlyph: "close"
            hasOptions: !active
            onClicked: Keyboard.use(modelData)
            onOptionsRequested: Keyboard.remove(modelData)
        }
    }
}
