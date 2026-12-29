import QtQuick

// What airplane mode turns off, and whether it leaves Bluetooth for what is using it.
Column {
    id: root
    spacing: 10

    ListRow {
        width: parent.width
        title: Translations.t.keepBluetooth
        // Never without the keyboard or the mouse, whatever is chosen.
        status: !Settings.airplaneSparesBluetooth && Airplane.hasInput ? Translations.t.staysOnForInput : Translations.t.keepBluetoothAbout
        hasSwitch: true
        checked: Settings.airplaneSparesBluetooth
        onClicked: Airplane.setSparesBluetooth(!checked)
    }
    Hint { width: parent.width; height: implicitHeight; text: Translations.t.airplaneAbout }
}
