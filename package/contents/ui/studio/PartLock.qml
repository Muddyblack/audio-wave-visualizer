import QtQuick
import "../text"
import "Schema.js" as Schema
import "Theme.js" as Theme

// "Keep this part" on the tab that edits it; the same lock as the chips above
// the presets.
Row {
    id: root
    required property var studio
    readonly property var part: studio.query.trim() === "" ? Schema.tabLock(studio.currentTab) : null
    visible: !!part
    height: visible ? implicitHeight : 0
    spacing: 8
    StudioSwitch {
        objectName: "partLockSwitch"
        checked: !!root.part && root.studio.lockedParts.indexOf(root.part.id) !== -1
        Accessible.name: label.text
        onToggled: root.studio.toggleLock(root.part.id)
    }
    Text {
        id: label
        width: root.width - x
        text: I18n.i18n("Lock: keep this part when I try another look")
        color: Theme.muted
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }
}
