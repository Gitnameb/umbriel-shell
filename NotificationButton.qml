import QtQuick

// Bell: how many notifications are unseen, or that they are silenced; otherwise it is not there. The list is in the launcher.
ShellButton {
    id: root
    visible: Notifications.unseen > 0 || Notifications.doNotDisturb
    glyph: Notifications.doNotDisturb ? "bell-off" : "bell"
    text: Notifications.unseen > 0 ? Notifications.unseen : ""
    textColor: Notifications.unseen > 0 ? Theme.accentText : Notifications.doNotDisturb ? Theme.mutedText : Theme.text

    Tooltip {
        anchorItem: root
        visible: root.hovered
        text: Notifications.doNotDisturb ? `${Translations.t.notifications}: ${Translations.t.doNotDisturb}` : Translations.t.notifications
    }
}
