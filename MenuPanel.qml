import QtQuick

// Background and column of every menu.
Rectangle {
    default property alias content: column.data

    implicitWidth: column.implicitWidth + 12
    implicitHeight: column.implicitHeight + 12
    radius: Theme.radius
    layer.enabled: Appearance.opacity < Appearance.faint
    layer.effect: TextShadow {}
    color: Theme.panel
    border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
    Column {
        id: column
        x: 6
        y: 6
        spacing: 2
    }
}
