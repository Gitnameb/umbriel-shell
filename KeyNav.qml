pragma Singleton
import QtQuick
import Quickshell

// Keyboard control for focusable elements: arrows move to the next one, Enter or Space presses it.
Singleton {
    function handle(item, event, press) {
        const forward = event.key === Qt.Key_Right || event.key === Qt.Key_Down;
        if (forward || event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
            item.nextItemInFocusChain(forward).forceActiveFocus();
        } else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
            // Holding the key down does not count as several presses.
            if (!event.isAutoRepeat) {
                press();
            }
        } else {
            return;
        }
        event.accepted = true;
    }
}
