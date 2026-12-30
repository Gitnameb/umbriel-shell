import QtQuick

// The two volumes of the computer: what is played, and what the shell warns with.
Column {
    id: root
    signal alertsRequested(bool byKeyboard)
    spacing: 4
    Caption { text: Translations.t.volume }
    AudioSlider { width: root.width; glyph: active ? "music" : "volume-off"; title: Translations.t.media; hasDetails: false }
    AlertSlider { width: root.width; hasDetails: true; onExpanded: byKeyboard => root.alertsRequested(byKeyboard) }
}
