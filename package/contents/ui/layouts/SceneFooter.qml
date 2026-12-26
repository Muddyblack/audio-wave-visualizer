import QtQuick
import QtQuick.Layouts

// Track text beside the playback buttons, or above them when it is centred, so
// both share the scene's axis.
GridLayout {
    id: footer
    required property var view
    property alias texts: texts
    readonly property bool centered: view.configuration.textAlign === "center"
    columns: centered ? 1 : 2
    columnSpacing: 12
    rowSpacing: 4
    Layout.fillWidth: true
    LayoutTexts {
        id: texts
        view: footer.view
        titleFactor: 1.3
        artistSize: 1
        Layout.fillWidth: true
    }
    LayoutDock {
        view: footer.view
        Layout.alignment: footer.centered ? Qt.AlignHCenter : Qt.AlignRight | Qt.AlignVCenter
    }
}
