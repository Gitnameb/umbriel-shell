import QtQuick
import Quickshell

// A rectangle with round corners, made of the pixels that have their center inside. The radius of a region gives corners that
// differ from each other and leave out part of what a rounded Rectangle paints.
Region {
    id: root
    property real left: 0
    property real top: 0
    property real right: 0
    property real bottom: 0
    property real corner: 0
    // What it must not pass, such as the end of its window.
    property real highest: -Infinity
    property real lowest: Infinity

    // Rectangles that together make the shape: each one starts some pixels further down, and is wider than the one before.
    readonly property var steps: {
        const size = Math.max(0, Math.min(corner, (right - left) / 2, (bottom - top) / 2));
        const steps = [];
        for (let row = 0; row <= size; row++) {
            const height = Math.max(0, size - row - 0.5);
            const side = Math.max(0, Math.round(size - Math.sqrt(size * size - height * height)));
            if (steps.length === 0 || side < steps[steps.length - 1].side) {
                steps.push({ row, side });
            }
            if (side === 0) {
                break;
            }
        }
        return steps;
    }
    readonly property Instantiator parts: Instantiator {
        model: root.steps.length
        Region {
            required property int index
            readonly property var step: root.steps[index] ?? { row: 0, side: 0 }
            x: root.left + step.side
            y: Math.max(root.highest, root.top + step.row)
            width: Math.max(0, root.right - root.left - 2 * step.side)
            height: Math.max(0, Math.min(root.lowest, root.bottom - step.row) - y)
        }
        onObjectAdded: root.collect()
        onObjectRemoved: root.collect()
    }
    function collect() {
        regions = Array.from({ length: parts.count }, (_, i) => parts.objectAt(i)).filter(r => r);
    }
}
