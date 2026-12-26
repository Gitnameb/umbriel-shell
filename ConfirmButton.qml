import QtQuick

// Button for what cannot be undone: it asks for a second click.
ShellButton {
    id: root
    property string label: ""
    property bool armed: false
    signal confirmed()

    focusable: true
    text: armed ? Translations.t.confirm.arg(label) : label
    textColor: Theme.warning
    onVisibleChanged: armed = false
    onClicked: {
        if (armed) {
            confirmed();
        }
        armed = !armed;
    }
}
