import QtQuick
import "../services"
import "../components"
import "tags"

// MangoWM tags of THIS bar's monitor (screenName is injected by BarSection).
// Click a dot to view that tag; scroll over the dots to step through existing tags.
// The focused workspace ball walks smoothly across intermediate dots when switching.
IslandContainer {
    id: root

    // A fresh array arrives with every MangoWM snapshot. The Repeater is driven by the COUNT
    // only, so tiles persist across updates (hover state survives, state changes animate).
    readonly property var tags: MangoService.tagsForMonitor(root.screenName) ?? []
    readonly property int tagTotal: root.tags.length
    readonly property int activeIndex: root.tags.findIndex(t => t?.active)
    readonly property real slotSize: Math.max(10, Math.round(Theme.badgeHeight * 0.62))
    readonly property real stepWidth: root.slotSize + Theme.badgeSpacing

    property real wheelAccumulator: 0
    property real ballPos: 0
    property bool _ballReady: false
    property real landPulse: 1.0

    function switchTo(tag) {
        if (!tag?.exists)
            return;
        if (tag.active)
            PopupService.toggle(PopupService.makeId("start", root.screenName));
        else
            MangoService.switchTag(root.screenName, tag.index);
    }

    // direction: +1 = next existing tag, -1 = previous existing tag (wraps around).
    function cycle(direction) {
        const list = root.tags;
        const n = list.length;
        if (n === 0)
            return;
        let current = root.activeIndex;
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
        root.wheelAccumulator %= 120;
        root.cycle(direction);
    }

    onScreenNameChanged: {
        if (root.screenName !== "" && !root._ballReady && root.activeIndex >= 0) {
            ballAnim.stop();
            root.ballPos = root.activeIndex;
            root._ballReady = true;
        }
    }

    onActiveIndexChanged: {
        if (root.activeIndex < 0) {
            ballAnim.stop();
            return;
        }
        if (root.screenName === "")
            return;
        if (!root._ballReady || !Theme.animEnabled) {
            ballAnim.stop();
            root.ballPos = root.activeIndex;
            root._ballReady = true;
            return;
        }
        if (root.ballPos >= root.tagTotal)
            root.ballPos = Math.max(0, root.tagTotal - 1);
        const dist = Math.abs(root.activeIndex - root.ballPos);
        if (dist < 0.01) {
            root.ballPos = root.activeIndex;
            return;
        }
        ballAnim.duration = Math.min(Theme.dur(440), Theme.dur(140) + Math.round(dist * Theme.dur(55)));
        ballAnim.to = root.activeIndex;
        ballAnim.restart();
    }

    Component.onCompleted: {
        if (root.screenName !== "" && root.activeIndex >= 0) {
            root.ballPos = root.activeIndex;
            root._ballReady = true;
        }
    }

    NumberAnimation {
        id: ballAnim
        target: root
        property: "ballPos"
        easing.type: Easing.InOutQuad
        onFinished: if (Theme.animEnabled) landAnim.restart()
    }

    SequentialAnimation {
        id: landAnim
        NumberAnimation { target: root; property: "landPulse"; to: 1.15; duration: Theme.dur(90); easing.type: Theme.easing }
        NumberAnimation { target: root; property: "landPulse"; to: 1.0; duration: Theme.durFast; easing.type: Theme.easing }
    }

    Item {
        id: track
        implicitWidth: dotRow.implicitWidth
        implicitHeight: Theme.badgeHeight

        Row {
            id: dotRow
            spacing: Theme.badgeSpacing
            height: parent.height

            Repeater {
                model: root.tagTotal

                delegate: TagTile {
                    id: tile
                    required property int index
                    tag: root.tags[tile.index] ?? null
                    slotSize: root.slotSize
                    isPrimaryActive: tile.index === root.activeIndex
                    ballProximity: root._ballReady && root.activeIndex >= 0
                                   ? Math.max(0, 1 - Math.abs(root.ballPos - tile.index)) : 0
                    onActivated: root.switchTo(tile.tag)
                }
            }
        }

        // Focused-workspace ball that walks across intermediate dots to reach the new workspace.
        Rectangle {
            id: activeBall

            readonly property real hop: Math.abs(Math.sin(root.ballPos * Math.PI))
            readonly property real centerX: root.ballPos * root.stepWidth + root.slotSize / 2
            readonly property real hopOffset: Math.round(root.slotSize * 0.12) * hop

            z: 2
            visible: root._ballReady && root.activeIndex >= 0 && root.tagTotal > 0
            width: root.slotSize * (1 + 0.24 * hop)
            height: root.slotSize * (1 - 0.16 * hop)
            x: centerX - width / 2
            y: (parent.height - height) / 2 - hopOffset
            radius: Math.min(width, height) / 2 * Theme.tagRoundness
            color: Theme.badgeFill
            scale: root.landPulse

            Behavior on color {
                ColorAnimation { duration: Theme.durFast }
            }
        }
    }

    // Attached to the island's inner row (tiles' MouseAreas don't consume wheel events).
    WheelHandler {
        target: null
        onWheel: event => root.handleWheel(event)
    }
}
