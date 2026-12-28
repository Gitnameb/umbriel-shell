import QtQuick
import QtQuick.Effects

// Soft shadow of the text and icons of a panel, instead of its background when it is almost gone. It is the effect of a layer.
MultiEffect {
    shadowEnabled: true
    shadowColor: Theme.background
    shadowOpacity: 1 - Appearance.opacity / Appearance.faint
    shadowBlur: 1
    blurMax: 3
    shadowVerticalOffset: 1
    autoPaddingEnabled: false
}
