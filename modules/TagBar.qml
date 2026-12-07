import QtQuick
import "../services"
import "../components"
import "tags"

// MangoWM tags of THIS bar's monitor (screenName is injected by BarSection).
// Click a tile to view that tag; scroll over the tiles to step through existing tags.
IslandContainer {
    id: root

    // A fresh array arrives with every MangoWM snapshot. The Repeater is driven by the COUNT
    // only, so tiles persist across updates (hover state survives, state changes animate).
    readonly property var tags: MangoService.tagsForMonitor(root.screenName) ?? []
    readonly property int tagTotal: root.tags.length
    property real wheelAccumulator: 0

    function switchTo(tag) {
        if (tag?.exists)
            MangoService.switchTag(root.screenName, tag.index);
    }

    // direction: +1 = next existing tag, -1 = previous existing tag (wraps around).
    function cycle(direction) {
        const list = root.tags;
        const n = list.length;
        if (n === 0)
            return;
        let current = list.findIndex(t => t?.active);
        if (current < 0)
            current = direction > 0 ? -1 : n;
        for (let step = 1; step <= n; step++) {
            const i = (((current + direction * step) % n) + n) % n;
            if (i === current)
                return;
            if (list[i]?.exists) {
                root.switchTo(list[i]);
                return;
            }
        }
    }

    // Accumulate so high-resolution touchpads step once per notch-equivalent (120).
    function handleWheel(event) {
        root.wheelAccumulator += event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
        if (Math.abs(root.wheelAccumulator) < 120)
            return;
        const direction = root.wheelAccumulator > 0 ? -1 : 1;   // wheel up = previous tag
        root.wheelAccumulator = 0;
        root.cycle(direction);
    }

    Repeater {
        model: root.tagTotal

        delegate: TagTile {
            id: tile
            required property int index
            tag: root.tags[tile.index] ?? null
            onActivated: root.switchTo(tile.tag)
        }
    }

    // Attached to the island's inner row (tiles' MouseAreas don't consume wheel events).
    WheelHandler {
        target: null
        onWheel: event => root.handleWheel(event)
    }
}
