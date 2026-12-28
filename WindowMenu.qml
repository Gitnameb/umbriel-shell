// Right-click menu of a window icon in the bar.
BarMenu {
    id: root
    property alias windowInfo: options.windowInfo
    property alias app: options.app
    signal chosen()

    WindowOptions { id: options; onChosen: { root.visible = false; root.chosen(); } }
}
