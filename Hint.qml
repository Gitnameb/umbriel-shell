import QtQuick

// Centered text for an empty page or list.
Text {
    height: 60
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    wrapMode: Text.Wrap
    color: Theme.mutedText
    font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
}
