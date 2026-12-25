import QtQuick
import "../../code/ColourStyle.js" as ColourStyle
import "../../code/Layouts.js" as Layouts
import "../../code/WaveMath.js" as WaveMath
import ".."
import "../text"

// Base of the scene layouts: the track as plain strings, the visualizer's
// colours and the frame clock. SceneDraw.js holds what they draw.
Item {
    id: scene
    objectName: "sceneRoot"
    required property var view
    readonly property var cfg: view.configuration
    readonly property bool bg: cfg.showBg
    readonly property int margin: bg ? 14 : 4
    // False in a closed popup or a hidden widget, where nothing may keep moving.
    readonly property bool running: visible && (view.visualizer.plasmoidVisible ?? true)
    readonly property bool still: (cfg.reducedMotion ?? false) || !running
    readonly property var bars: visible ? view.visualizer.bars ?? [] : []
    readonly property real barRange: view.visualizer.maxRange ?? 1000

    readonly property string title: view.idleMessage ? I18n.i18n("Nothing playing") : view.trackUnknown ? I18n.i18n("No track metadata") : view.displayTrack
    readonly property string artist: view.idleMessage ? I18n.i18n("Start music in any player") : view.artist || view.sourceHint
    readonly property string source: (cfg.showSource ?? false) && view.hasPlayer ? view.sourceName : ""

    // The visualizer's colour mode paints whatever stands in for it. Rainbow
    // and reactive hues move with every audio frame: give them to plain items
    // only. A Canvas would repaint and upload its bitmap each time.
    readonly property bool drifting: running && !(cfg.reducedMotion ?? false) && (cfg.vizColorMode === "rainbow" || (cfg.hueReactive ?? false))
    readonly property var colorStops: stopsAt(drifting ? view.visualizer.high ?? 0.5 : 0.5, drifting ? view.visualFrameTime / 1000 : 0)
    // For a Canvas: the same colours, moving twice a second.
    readonly property real slowSeconds: drifting ? Math.floor(view.visualFrameTime / 500) / 2 : 0
    readonly property var canvasStops: stopsAt(0.5, slowSeconds)
    function stopsAt(high, seconds) {
        const mode = cfg.vizColorMode ?? "solid";
        return WaveMath.colorStops(view.waveColor, mode, mode === "custom" ? cfg.vizCustomColors : cfg.vizPalette, view.coverColor1, view.coverColor2, cfg.hueReactive ?? false, high, seconds, cfg.reducedMotion ?? false);
    }
    function colorAt(position) {
        return ColourStyle.sample(colorStops, position);
    }
    function canvasColorAt(position) {
        return ColourStyle.sample(canvasStops, position);
    }

    implicitWidth: Layouts.size(cfg)[0]
    implicitHeight: Layouts.size(cfg)[1]

    // Seconds between two audio frames while the music plays.
    signal advanced(real seconds)
    property real _lastFrame: -1
    Connections {
        target: scene.view
        enabled: scene.view.isPlaying && !scene.still
        ignoreUnknownSignals: true
        function onVisualFrameTimeChanged() {
            const now = scene.view.visualFrameTime;
            if (scene._lastFrame >= 0)
                scene.advanced(Math.max(0, Math.min(250, now - scene._lastFrame)) / 1000);
            scene._lastFrame = now;
        }
        function onIsPlayingChanged() {
            scene._lastFrame = -1;
        }
    }

    // Say what broke instead of standing still; WaveArea has the message.
    Loader {
        anchors.fill: parent
        z: 10
        active: scene.view.visualizer.backendFailed ?? false
        sourceComponent: Rectangle {
            color: "#d9101318"
            radius: 10
            LayoutWave {
                view: scene.view
                textColor: "#ffffff"
                anchors.fill: parent
                anchors.margins: 12
            }
        }
    }
}
