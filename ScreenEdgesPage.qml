import QtQuick

// The edges of the screen in use that are left black, as for a panel with stains or a frame that covers it.
Column {
    id: root
    // As in Umbriel: top, right, bottom and left.
    readonly property var names: [Translations.t.edgeTop, Translations.t.edgeRight, Translations.t.edgeBottom, Translations.t.edgeLeft]
    // Applied once the slider stops, as the menu can move with it.
    property var wanted: Screens.edges
    spacing: 8

    Timer { id: apply; interval: 500; onTriggered: Screens.setEdges(root.wanted) }
    Connections {
        target: Screens
        function onEdgesChanged() { root.wanted = Screens.edges; }
    }
    Hint { width: parent.width; height: implicitHeight + 8; text: Translations.t.edgesAbout }
    Repeater {
        // In the order they are looked for: the ones above and below first.
        model: [0, 2, 3, 1]
        QuickSlider {
            required property int modelData
            readonly property int most: Screens.mostEdge(modelData)
            width: root.width
            glyph: "computer"
            title: root.names[modelData]
            value: root.wanted[modelData] / most
            // Four pixels.
            stepSize: 4 / most
            valueText: `${root.wanted[modelData]} px`
            onMoved: newValue => {
                const edges = [...root.wanted];
                edges[modelData] = Math.round(newValue * most / 4) * 4;
                root.wanted = edges;
                apply.restart();
            }
        }
    }
}
