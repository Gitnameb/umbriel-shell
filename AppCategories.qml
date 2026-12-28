import QtQuick
import Quickshell

// Row of categories above the applications of the launcher. Only the chosen one says its name.
Row {
    id: root
    // The ones that have some application.
    readonly property var shown: {
        const used = [].concat(...DesktopEntries.applications.values.map(app => Apps.categoriesOf(app)));
        return ["all", ...Apps.categories.map(c => c.name).filter(name => used.includes(name))];
    }
    property string chosen: "all"
    spacing: 4

    function move(step) {
        const i = shown.indexOf(chosen) + step;
        chosen = shown[Math.max(0, Math.min(shown.length - 1, i))];
    }

    Repeater {
        model: root.shown
        ShellButton {
            id: button
            required property string modelData
            readonly property string name: Translations.t.appCategories[modelData]
            glyph: Apps.categories.find(c => c.name === modelData)?.glyph ?? "apps"
            text: active ? name : ""
            active: root.chosen === modelData
            textColor: active ? Theme.accent : hovered ? Theme.text : Theme.mutedText
            padding: 10
            implicitHeight: 32
            radius: 16
            onClicked: root.chosen = modelData
            Tooltip { anchorItem: button; visible: button.hovered && !button.active; text: button.name }
        }
    }
}
