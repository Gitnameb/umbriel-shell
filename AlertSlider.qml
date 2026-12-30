import QtQuick

// Volume of the notifications and the alarms. The icon only silences the notifications: an alarm that is not heard is of no use.
QuickSlider {
    glyph: active ? "bell" : "bell-off"
    title: Translations.t.alerts
    hasSwitch: true
    active: Settings.notificationSound
    worksWhenOff: true
    value: Settings.alertVolume
    onMoved: newValue => AlertSounds.setVolume(newValue)
    onToggled: {
        Settings.notificationSound = !Settings.notificationSound;
        if (Settings.notificationSound) {
            AlertSounds.hear();
        }
    }
}
