import QtQuick

// Follow the live container role, including replacement of a player with the
// same D-Bus name. Both the inline view and popup consume this selection.
ListView {
    id: root
    required property int selectedIndex
    readonly property var player: currentItem?.container ?? null

    visible: false
    interactive: false
    width: 1
    height: 1
    // With a single player, use its concrete row even while the automatic
    // selection (row zero) is catching up after a service restart.
    currentIndex: count === 0 ? -1 : count === 2 ? 1 : Math.min(selectedIndex, count - 1)
    delegate: Item {
        required property var container
        width: 1
        height: 1
    }
}
