import QtQuick

// Column that scrolls when it does not fit.
Flickable {
    id: root
    property real maxHeight: 400
    // The wheel moves the column and not the sliders in it, unless everything fits.
    property bool keepsWheel: false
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
    SmoothWheel { list: root }
    Column {
        id: column
        width: root.width
        spacing: 10
    }
}
