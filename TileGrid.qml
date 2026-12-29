import QtQuick

// The quick settings in two columns. Four rows are seen, and the rest are found by scrolling, always by whole rows.
Item {
    id: root
    default property alias tiles: grid.data
    readonly property int spacing: 8
    readonly property int rowHeight: 56 + spacing
    readonly property int visibleRows: 4

    function reset() {
        wheel.motion.stop();
        list.contentY = 0;
    }

    implicitHeight: Math.min(grid.implicitHeight, visibleRows * rowHeight - spacing)

    Flickable {
        id: list
        anchors.fill: parent
        contentHeight: grid.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        onMovementEnded: settle.restart()
        // One tile less may leave it beyond the end.
        onContentHeightChanged: settle.restart()

        // The keyboard brings its tile into view.
        readonly property var focused: Window.activeFocusItem
        onFocusedChanged: {
            for (let item = focused; item; item = item.parent) {
                if (item === grid) {
                    const row = Math.floor(focused.mapToItem(grid, 0, focused.height / 2).y / root.rowHeight);
                    const first = Math.round(contentY / root.rowHeight);
                    wheel.goTo(Math.max(row - root.visibleRows + 1, Math.min(first, row)) * root.rowHeight);
                    return;
                }
            }
        }
        SmoothWheel {
            id: wheel
            list: list
            distance: root.rowHeight
            onScrolled: settle.restart()
        }
        // Fingers can leave it between two rows.
        Timer {
            id: settle
            interval: 200
            onTriggered: {
                if (!list.moving) {
                    wheel.goTo(Math.round(list.contentY / root.rowHeight) * root.rowHeight);
                }
            }
        }
        Grid {
            id: grid
            columns: 2
            spacing: root.spacing
        }
    }
    // In the margin of the panel, it tells that there are more.
    Rectangle {
        visible: list.contentHeight > list.height
        x: root.width + 5
        width: 3
        height: root.height
        radius: 1.5
        color: Theme.highlight
        Rectangle {
            y: parent.height * list.contentY / list.contentHeight
            width: parent.width
            height: parent.height * list.height / list.contentHeight
            radius: 1.5
            color: Theme.mutedText
        }
    }
}
