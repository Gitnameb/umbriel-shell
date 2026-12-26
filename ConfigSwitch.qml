import QtQuick

// Row that turns an option of Umbriel on or off. Without the option, it is not there.
ListRow {
    property string key: ""
    property var valueOn: true
    property var valueOff: false
    readonly property var value: UmbrielSettings.value(key)

    visible: value !== undefined
    hasSwitch: true
    checked: value === valueOn
    onClicked: UmbrielSettings.set(key, checked ? valueOff : valueOn)
}
