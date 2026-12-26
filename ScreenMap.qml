import QtQuick
import Quickshell

// The screens as they are on the desk: dragging one, or moving it with the arrows, says where it is. A click chooses it.
Rectangle {
    id: root
    readonly property var bounds: Screens.boundsOf(Screens.all.map(s => Screens.rectOf(s)))
    // Room around them, to drag one to the other side of another.
    readonly property real ratio: Math.min((width - 24) / (bounds.width * 1.5), (height - 24) / (bounds.height * 1.5))
    height: 170
    radius: 14
    color: Theme.surface

    Repeater {
        model: ScriptModel { values: Screens.all; objectProp: "name" }
        Rectangle {
            id: tile
            required property var modelData
            readonly property var place: Screens.rectOf(modelData)
            readonly property real homeX: root.width / 2 + (place.x - root.bounds.x - root.bounds.width / 2) * root.ratio
            readonly property real homeY: root.height / 2 + (place.y - root.bounds.y - root.bounds.height / 2) * root.ratio
            readonly property bool isChosen: Screens.current?.name === modelData.name
            x: homeX + 1
            y: homeY + 1
            z: drag.active ? 1 : 0
            width: place.width * root.ratio - 2
            height: place.height * root.ratio - 2
            radius: 6
            color: hover.hovered || drag.active ? Theme.highlight : Theme.panel
            border { width: isChosen || activeFocus ? 2 : 1; color: isChosen || activeFocus ? Theme.accent : Theme.mutedText }
            activeFocusOnTab: true
            Keys.onPressed: event => {
                const step = ({ [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] })[event.key];
                if (step) {
                    Screens.moveBeyond(modelData, step[0], step[1]);
                    event.accepted = true;
                } else {
                    KeyNav.handle(tile, event, () => Screens.chosenName = modelData.name);
                }
            }

            Text {
                anchors.centerIn: parent
                width: parent.width - 8
                horizontalAlignment: Text.AlignHCenter
                text: Screens.nameOf(tile.modelData)
                color: Theme.text
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize - 1 }
            }
            HoverHandler { id: hover; cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor }
            TapHandler { onTapped: Screens.chosenName = tile.modelData.name }
            DragHandler {
                id: drag
                // It moves by itself, for the place not to lose its binding.
                target: null
                enabled: Screens.trial === null
                onActiveTranslationChanged: {
                    if (active) {
                        shift.x = activeTranslation.x;
                        shift.y = activeTranslation.y;
                    }
                }
                onActiveChanged: {
                    if (active) {
                        Screens.chosenName = tile.modelData.name;
                        return;
                    }
                    Screens.move(tile.modelData, tile.place.x + shift.x / root.ratio, tile.place.y + shift.y / root.ratio);
                    shift.x = 0;
                    shift.y = 0;
                }
            }
            transform: Translate { id: shift }
        }
    }
}
