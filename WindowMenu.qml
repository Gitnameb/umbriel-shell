// Right-click menu of a window icon in the bar.
BarMenu {
    id: root
    property alias windowInfo: options.windowInfo
    property alias app: options.app

    growRight: true
    WindowOptions { id: options; onChosen: root.visible = false }
}
