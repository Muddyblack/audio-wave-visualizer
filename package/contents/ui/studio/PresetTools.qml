import QtQuick
import "../text"
import "Schema.js" as Schema
import "Theme.js" as Theme

// Category filter and the parts of the current look that stay while others are tried.
Column {
    id: tools
    required property var studio
    property bool showFilter: false
    spacing: 10
    StudioSelect {
        visible: tools.showFilter
        width: Math.min(170, tools.width)
        options: Schema.FILTERS.map(p => [p[0], p[0] === "all" ? I18n.noop("All categories") : p[1]])
        value: tools.studio.presetFilter
        Accessible.name: I18n.i18n("Preset category")
        onChosen: value => tools.studio.presetFilter = value
    }
    Column {
        width: parent.width
        spacing: 6
        Text {
            width: parent.width
            text: I18n.i18n("Lock what you like. Presets, Surprise me and daily looks leave it alone.")
            color: Theme.muted
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }
        StudioChips {
            objectName: "lockChips"
            width: parent.width
            options: Schema.LOCK_PARTS.map(part => [part.id, part.label])
            value: tools.studio.lockedParts
            onActivated: value => tools.studio.update({
                    lockedParts: value.join(",")
                })
        }
    }
}
