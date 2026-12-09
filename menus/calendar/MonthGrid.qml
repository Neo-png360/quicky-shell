import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../components"

// Monday-first month view: uppercase 2-letter weekday header + 6x7 day cells.
// Today is drawn as a circular Active highlight badge with contrasting text.
GridLayout {
    id: root

    property int year: 2000
    property int month: 0
    property int todayKey: 0
    property bool active: true

    readonly property real cellSize: Math.round(Theme.menuRowHeight * 0.88)
    readonly property var dayHeaders: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]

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
                key: d.getFullYear() * 10000 + (d.getMonth() + 1) * 100 + d.getDate()
            });
        }
        return out;
    }

    columns: 7
    rowSpacing: Math.round(4 * Theme.fontScale)
    columnSpacing: Math.round(2 * Theme.fontScale)
    Layout.fillWidth: true

    // ── Weekday header (MO … SU) ────────────────────────────────
    Repeater {
        model: root.dayHeaders

        delegate: StyledText {
            required property string modelData

            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.bottomMargin: 2
            horizontalAlignment: Text.AlignHCenter
            text: modelData
            color: Theme.badgeFill
            font.pixelSize: Theme.menuFontSizeSmall
            font.weight: Font.Bold
        }
    }

    // ── Day cells ───────────────────────────────────────────────
    Repeater {
        model: root.cells

        delegate: Item {
            id: cell

            required property var modelData
            readonly property bool isToday: modelData.inMonth && modelData.key === root.todayKey

            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: root.cellSize

            Rectangle {
                anchors.centerIn: parent
                width: root.cellSize
                height: root.cellSize
                radius: height / 2
                color: cell.isToday ? Theme.accent : "transparent"

                StyledText {
                    anchors.centerIn: parent
                    text: String(cell.modelData.day)
                    color: cell.isToday ? Theme.contrastOn(Theme.accent)
                         : !cell.modelData.inMonth ? Theme.textFaint
                         : Theme.text
                    font.weight: Theme.fontWeight
                }
            }
        }
    }
}
