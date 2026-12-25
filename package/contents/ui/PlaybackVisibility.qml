import QtQuick

// Decides whether the widget is on screen. Without a player "Keep visible"
// decides; with "Hide when paused" a paused player hides it as well.
QtObject {
    id: root
    required property var configuration
    required property bool hasPlayer
    required property bool isPlaying
    // The pointer or an open popup keeps a widget that is still on screen, so
    // its play button stays within reach. It never brings a hidden one back.
    property bool held: false
    readonly property bool shown: hasPlayer ? isPlaying || lingering || !(configuration.hideWhenPaused ?? false) : (configuration.alwaysVisible ?? false)

    // Players report a short pause between tracks; wait before hiding.
    property bool lingering: false
    onIsPlayingChanged: {
        lingering = !isPlaying;
        if (isPlaying)
            grace.stop();
        else
            grace.restart();
    }
    onHeldChanged: if (!held && lingering)
        grace.restart()
    readonly property Timer grace: Timer {
        interval: 1500
        onTriggered: if (!root.held)
            root.lingering = false
    }
}
