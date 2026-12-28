import QtQuick

// Column that scrolls when it does not fit.
Flickable {
    id: root
    property real maxHeight: 400
    property real scrolledAt: 0
    property point scrolledFrom
    // A slider that ends up under the pointer while the column goes by must not take the wheel: only after a pause, and with the
    // pointer taken to it. place is that of the pointer, in the window.
    function keepsWheel(place) {
        return scrolledAt > 0 && (Date.now() - scrolledAt < 300 || Math.hypot(place.x - scrolledFrom.x, place.y - scrolledFrom.y) < 8);
    }
    default property alias rows: column.data

    // The keyboard brings its row into view.
    readonly property var focused: Window.activeFocusItem
    onFocusedChanged: {
        for (let item = focused; item; item = item.parent) {
            if (item === column) {
                const top = focused.mapToItem(column, 0, 0).y;
                contentY = Math.max(top + focused.height - height, Math.min(contentY, top));
                return;
            }
        }
    }

    height: Math.min(contentHeight, maxHeight)
    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    SmoothWheel {
        list: root
        onScrolled: place => {
            root.scrolledAt = Date.now();
            root.scrolledFrom = place;
        }
    }
    Column {
        id: column
        width: root.width
        spacing: 10
    }
}
