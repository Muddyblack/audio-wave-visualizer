import ".."

// Playback time for scenes that show it without a progress bar.
PlaybackClock {
    required property var view
    player: view.player
    playing: view.isPlaying
    track: view.trackIdentity
    unitScale: view.positionUnitsPerSecond
    active: visible && (view.visualizer.plasmoidVisible ?? true)
    updateInterval: 250
}
