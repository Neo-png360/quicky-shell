import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Monday-first month view: weekday header + 6×7 day cells (42, incl. adjacent months).
// Controlled by the owner: `year`, `month` (0-based, like JS Date), `todayKey` (yyyymmdd).
GridLayout {
    id: root

    property int year: 2000
    property int month: 0
    property int todayKey: 0
    property bool active: true

    readonly property real cellHeight: Math.round(Theme.menuRowHeight * 0.8)

    // Recomputed only when year/month change (todayKey is compared per cell).
    readonly property var cells: {
        if (!root.active)
            return [];
        const first = new Date(root.year, root.month, 1);
        const offset = (first.getDay() + 6) % 7;          // Monday = column 0
        const out = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(root.year, root.month, 1 - offset + i);
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === root.month,
                weekend: i % 7 >= 5,
                key: d.getFullYear() * 10000 + (d.getMonth() + 1) * 100 + d.getDate()
            });
        }
        return out;
    }

    columns: 7
    rowSpacing: 2
    columnSpacing: 2
    Layout.fillWidth: true

    // ── Weekday header (Mon … Sun) ──────────────────────────────
    Repeater {
        model: 7

        delegate: StyledText {
            required property int index

            Layout.fillWidth: true
            Layout.preferredWidth: 1          // equal-width columns
            horizontalAlignment: Text.AlignHCenter
            text: Qt.locale().dayName((index + 1) % 7, Locale.ShortFormat)
            color: index >= 5 ? Theme.textFaint : Theme.textDim
            font.pixelSize: Theme.menuFontSizeSmall
            font.weight: Font.Bold
        }
    }

    // ── Day cells ───────────────────────────────────────────────
    Repeater {
        model: root.cells

        delegate: Rectangle {
            id: cell

            required property var modelData
            readonly property bool isToday: modelData.inMonth && modelData.key === root.todayKey

            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: root.cellHeight
            radius: Theme.badgeRadius
            color: isToday ? Theme.badgeFill : "transparent"

            StyledText {
                anchors.centerIn: parent
                text: String(cell.modelData.day)
                color: cell.isToday ? Theme.badgeFg
                     : !cell.modelData.inMonth ? Theme.textFaint
                     : cell.modelData.weekend ? Qt.alpha(Theme.text, 0.75)
                     : Theme.text
                font.weight: cell.isToday ? Font.Bold : Font.Medium
            }
        }
    }
}
