import QtQuick

// Wi-Fi: the icon shows the signal and the menu shows nearby networks.
ShellButton {
    id: root
    visible: Wifi.device !== null
    glyph: Wifi.glyph
    textColor: Wifi.network ? Theme.text : Theme.mutedText
    active: menu.visible
    onClicked: Menus.toggle(menu)

    Tooltip { anchorItem: root; visible: root.hovered && !menu.visible; text: `Wi-Fi: ${Wifi.network?.name ?? Translations.t.notConnected}` }
    BarMenu {
        id: menu
        anchorItem: root
        PageHeader {
            width: 300
            title: "Wi-Fi"
            hasOptions: true
            hasSwitch: true
            checked: Wifi.isOn
            onToggled: Wifi.toggle()
            onOptionsRequested: Menus.openPage("wifi")
        }
        ScrollColumn {
            width: 300
            maxHeight: 370
            WifiList { width: parent.width; active: menu.visible }
        }
    }
    Connections {
        target: Wifi
        function onAboutToAskPassword() { menu.visible = false; }
    }
}
