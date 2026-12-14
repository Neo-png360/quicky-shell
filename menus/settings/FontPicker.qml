import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Inline font family dropdown: a searchable list of usable fonts in the bar font, plus ONE
// preview line in the highlighted family (per-row previews flooded the log with Qt
// "minimum bearings" warnings). Enter picks the highlighted one (or the typed name).
ColumnLayout {
    id: root

    property string label: "Font family"
    property string current: ""
    signal picked(string family)

    property bool expanded: false
    property string query: ""
    property int highlighted: 0
    // Loaded only while expanded so opening Settings doesn't spawn fc-list unnecessarily.
    readonly property var families: root.expanded ? FontService.families : []
    readonly property string previewFamily: root.matches[root.highlighted] ?? root.current
    readonly property var matches: {
        if (!root.expanded) return [];
        const q = root.query.trim().toLowerCase();
        return q === "" ? root.families : root.families.filter(f => f.toLowerCase().includes(q));
    }
    readonly property real rowHeight: Math.round(Theme.menuRowHeight * 0.95)

    function choose(family) {
        const f = String(family ?? "").trim();
        if (f !== "") root.picked(f);
        root.expanded = false;
    }

    function _syncHighlight(center) {
        if (!root.expanded) return;
        const idx = root.query === "" ? Math.max(0, root.matches.indexOf(root.current)) : 0;
        root.highlighted = idx;
        if (center)
            Qt.callLater(() => { if (root && root.expanded && list) list.positionViewAtIndex(root.highlighted, ListView.Center); });
    }

    spacing: 4
    Layout.fillWidth: true

    onFamiliesChanged: if (root.expanded && root.query === "") root._syncHighlight(true)
    onExpandedChanged: {
        if (!root.expanded) { FontService.releaseList(); return; }
        FontService.ensureLoaded();
        search.clear();
        root._syncHighlight(true);
        Qt.callLater(() => { if (root && root.expanded && search) search.focusInput(); });
    }
    Component.onDestruction: if (root.expanded) FontService.releaseList()
    onQueryChanged: root.highlighted = 0

    StyledText { text: root.label; Layout.fillWidth: true }

    // ── Closed state: current font + chevron ────────────────────
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Math.round(30 * Theme.fontScale)
        radius: Theme.badgeRadius
        color: buttonMouse.containsMouse ? Theme.surfaceHover : Theme.surface
        border.width: 1
        border.color: root.expanded ? Theme.badgeFill : Theme.border

        StyledText {
            anchors.left: parent.left; anchors.right: chevron.left; anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Math.round(Theme.menuPadding * 0.7)
            text: root.current
            font.family: Theme.fontFamily
        }
        ThemedIcon {
            id: chevron
            anchors.right: parent.right; anchors.rightMargin: Math.round(Theme.menuPadding * 0.6)
            anchors.verticalCenter: parent.verticalCenter
            name: "chevron-right"
            rotation: root.expanded ? -90 : 90
            color: Theme.textDim
            size: Math.round(Theme.menuIconSize * 0.8)
            Behavior on rotation { NumberAnimation { duration: Theme.durFast; easing.type: Theme.easing } }
        }
        MouseArea {
            id: buttonMouse
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    // ── Open state: search + list ───────────────────────────────
    SearchField {
        id: search
        visible: root.expanded
        placeholder: "Search " + root.families.length + " fonts…"
        onTextChanged: root.query = text
        onMoveUp: {
            root.highlighted = Math.max(0, root.highlighted - 1);
            list.positionViewAtIndex(root.highlighted, ListView.Contain);
        }
        onMoveDown: {
            root.highlighted = Math.max(0, Math.min(root.matches.length - 1, root.highlighted + 1));
            list.positionViewAtIndex(root.highlighted, ListView.Contain);
        }
        onAccepted: root.choose(root.matches[root.highlighted] ?? search.text)
        Keys.onEscapePressed: event => {
            if (root.expanded) { root.expanded = false; event.accepted = true; }
        }
    }

    ListView {
        id: list
        visible: root.expanded
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(root.matches.length, 7) * root.rowHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.expanded ? root.matches : []
        currentIndex: root.highlighted
        highlightFollowsCurrentItem: false

        delegate: Rectangle {
            id: row
            required property string modelData
            required property int index
            readonly property bool active: modelData === root.current

            width: list.width
            height: root.rowHeight
            radius: Theme.badgeRadius
            color: index === root.highlighted ? Theme.surfaceHover : "transparent"

            StyledText {
                anchors.left: parent.left
                anchors.right: check.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Math.round(Theme.menuSpacing * 0.8)
                text: row.modelData
                elide: Text.ElideRight
                font.weight: Theme.fontWeight
            }
            ThemedIcon {
                id: check
                anchors.right: parent.right
                anchors.rightMargin: Math.round(Theme.menuSpacing * 0.8)
                anchors.verticalCenter: parent.verticalCenter
                visible: row.active
                name: "check"
                color: Theme.accent
                size: Math.round(Theme.menuIconSize * 0.8)
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: root.highlighted = row.index
                onClicked: root.choose(row.modelData)
            }
        }
    }

    // One preview line in the highlighted family (hover / arrow keys move it).
    StyledText {
        visible: root.expanded && root.matches.length > 0
        Layout.fillWidth: true
        Layout.topMargin: 2
        text: "The quick brown fox · 0123456789"
        font.family: root.previewFamily
        // Fixed height + clip: a font with broken metrics can't stretch the menu.
        Layout.preferredHeight: root.rowHeight
        clip: true
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
    }

    StyledText {
        visible: !Theme.fontUsable && root.current === Theme.requestedFont
        Layout.fillWidth: true
        text: "\"" + root.current + "\" has broken sizes or no Latin letters, so the bar uses "
              + Theme.fontFamily + " instead. Pick another font."
        color: Theme.urgent
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.menuFontSizeSmall
    }

    StyledText {
        visible: root.expanded && root.matches.length === 0
        Layout.fillWidth: true
        text: "No installed font matches — Enter uses \"" + root.query + "\" anyway"
        dim: true
        wrapMode: Text.WordWrap
        font.pixelSize: Theme.menuFontSizeSmall
    }
}
