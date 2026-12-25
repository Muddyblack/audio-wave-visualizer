.pragma library

// Design sizes at 1×. `compact` is showMpris=false.
const SIZES = {
    visualizer: [360, 200],
    classic: [360, 104],
    mirrored: [360, 104],
    inline: [360, 104],
    hero: [340, 138],
    stacked: [320, 200],
    strip: [460, 46],
    poster: [360, 112],
    orbit: [250, 332],
    lyrics: [380, 320],
    skyline: [440, 232],
    sleeve: [300, 280],
    tape: [340, 214],
    needles: [380, 206],
    bigtype: [440, 210],
    flap: [420, 200],
    pillicon: [30, 30],
    compact: [200, 84]
};

// Layouts the widget can draw; other stored values fall back to Classic.
const MODES = ["visualizer", "classic", "mirrored", "inline", "hero", "stacked", "poster", "strip", "orbit", "lyrics", "skyline", "sleeve", "tape", "needles", "bigtype", "flap", "pill", "pillicon"];

// Scenes draw their own picture instead of the chosen visualizer. Tape still
// shows it, in the cassette window.
const SCENES = ["skyline", "sleeve", "tape", "needles", "bigtype", "flap"];

function mode(configuration) {
    const value = configuration.layoutMode || "classic";
    // Explicit panel and visualizer-only layouts ignore the legacy compact switch.
    if (value === "pill" || value === "pillicon" || value === "visualizer")
        return value;
    if (!configuration.showMpris)
        return "compact";
    return MODES.indexOf(value) === -1 ? "classic" : value;
}

function size(configuration) {
    const current = mode(configuration);
    if (current === "pill")
        return [configuration.pillMaxWidth || 300, 30];
    if (current === "lyrics")
        return [Math.max(240, Math.min(900, configuration.lyricsWidth ?? 380)), Math.max(180, Math.min(800, configuration.lyricsHeight ?? 320))];
    if (current === "poster")
        return [360, configuration.posterLines === 2 ? 144 : 112];
    return SIZES[current];
}
