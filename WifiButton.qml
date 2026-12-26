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
        WifiList { active: menu.visible }
    }
    Connections {
        target: Wifi
        function onAboutToAskPassword() { menu.visible = false; }
    }
}
