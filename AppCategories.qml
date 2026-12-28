import QtQuick

// Row of categories above the applications of the launcher. Only the chosen one says its name. The wheel moves it when
// they do not fit.
Flickable {
    id: root
    readonly property var shown: [{ id: "all", glyph: "apps", name: Translations.t.appCategories.all }, ...Categories.shown]
    property string chosen: "all"

    function move(step) {
        const i = shown.findIndex(c => c.id === chosen) + step;
        chosen = shown[Math.max(0, Math.min(shown.length - 1, i))].id;
    }
    // The chosen one was removed or hidden.
    onShownChanged: {
        if (!shown.some(c => c.id === chosen)) {
            chosen = "all";
        }
    }

    implicitHeight: 32
    contentWidth: row.width
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    function reveal(item) {
        if (!item) {
            return;
        }
        contentX = Math.max(0, Math.min(Math.max(0, contentWidth - width), Math.max(item.x + item.width - width, Math.min(contentX, item.x))));
    }

    Row {
        id: row
        spacing: 4
        Repeater {
            model: root.shown
            ShellButton {
                id: button
                required property var modelData
                glyph: modelData.glyph
                text: active ? modelData.name : ""
                active: root.chosen === modelData.id
                textColor: active ? Theme.accent : hovered ? Theme.text : Theme.mutedText
                padding: 10
                implicitHeight: 32
                radius: 16
                scrollable: root.contentWidth > root.width
                onScrolled: steps => root.contentX = Math.max(0, Math.min(root.contentWidth - root.width, root.contentX - steps * 60))
                onClicked: root.chosen = modelData.id
                // Once it has its new width.
                onActiveChanged: {
                    if (active) {
                        Qt.callLater(root.reveal, button);
                    }
                }
                Tooltip { anchorItem: button; visible: button.hovered && !button.active; text: button.modelData.name }
            }
        }
    }
}
