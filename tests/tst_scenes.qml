import QtQuick
import QtTest
import "../package/contents/ui"
import "../package/contents/ui/studio" as Studio
import "../package/contents/ui/studio/Schema.js" as Schema
import "../package/contents/code/ConfigDefaults.js" as ConfigDefaults
import "../package/contents/code/Layouts.js" as LayoutSizes
import "../package/contents/code/SceneDraw.js" as SceneDraw

// Skyline, Sleeve, Tape, Needles, Big type and Flap board.
TestCase {
    id: testCase
    name: "Scenes"
    when: windowShown
    visible: true
    width: 520
    height: 400
    readonly property var defaults: ConfigDefaults.values

    QtObject {
        id: backend
        property var bars: [900, 600, 300, 100, 500, 800, 200, 700]
        property int numBars: 8
        property real maxRange: 1000
        property real frameTimeMs: 1000
        property bool hasAudio: true
        property bool backendFailed: false
        property string backendCode: ""
        property string backendMessage: "Broken"
        property string backendAction: ""
        property string backendHint: ""
        property bool plasmoidVisible: true
        property real bass: 0.4
        property real mid: 0.4
        property real high: 0.4
        property bool attack: false
        property var stereoSamples: []
        property var previousStereo: []
        property string stereoStatus: ""
    }
    Studio.SamplePlayer {
        id: samplePlayer
    }
    VisualizerView {
        id: subject
        visualizer: backend
        player: samplePlayer
        isPlaying: true
        samplePlayback: true
        positionUnitsPerSecond: 1
        configuration: testCase.defaults
        width: LayoutSizes.size(configuration)[0]
        height: LayoutSizes.size(configuration)[1]
    }
    function show(mode, extra) {
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: mode,
            showBg: false
        }, extra ?? {});
        waitForRendering(subject);
    }
    function init() {
        failOnWarning(/TypeError|ReferenceError|Unable|Binding loop/);
        backend.bars = [900, 600, 300, 100, 500, 800, 200, 700];
        backend.stereoSamples = [];
        backend.backendFailed = false;
        subject.isPlaying = true;
        subject.visible = true;
        samplePlayer.trackIndex = 0;
        samplePlayer.position = 91;
    }

    function test_everySceneIsRegistered() {
        for (const mode of LayoutSizes.SCENES) {
            verify(LayoutSizes.MODES.includes(mode));
            verify(LayoutSizes.SIZES[mode] !== undefined, mode + " has a design size");
            verify(Schema.PRESETS.some(p => p.s.layoutMode === mode), mode + " has a preset");
            show(mode);
            compare(subject.layoutMode, mode);
            verify(findChild(subject, "playArea").visible, mode + " keeps its buttons");
        }
    }
    function canvases(item, found) {
        // The small wave inside the cassette is the regular visualizer.
        if (item.canvasSize !== undefined && item.look !== undefined)
            found.push(item);
        for (const child of item.children)
            canvases(child, found);
        return found;
    }
    function test_movingColoursDoNotRepaint_data() {
        const rows = [];
        for (const mode of LayoutSizes.SCENES)
            for (const reduced of [false, true])
                rows.push({
                    tag: mode + (reduced ? " reduced" : ""),
                    mode: mode,
                    reduced: reduced
                });
        return rows;
    }
    // Plasma once grew by gigabytes; a Canvas per building and frame is how
    // that kind of load comes back.
    function test_movingColoursDoNotRepaint(data) {
        backend.frameTimeMs = 1000;
        show(data.mode, {
            vizColorMode: "rainbow",
            hueReactive: true,
            reducedMotion: data.reduced,
            showTimes: false
        });
        wait(150);
        let paints = 0;
        const found = canvases(subject, []);
        verify(found.every(canvas => canvas.visible));
        const count = () => paints++;
        for (const canvas of found)
            canvas.paint.connect(count);
        const color = String(findChild(subject, "sceneRoot").colorAt(0));
        for (let frame = 0; frame < 58; frame++) {
            backend.frameTimeMs += 34;
            backend.high = frame % 2 ? 0.2 : 0.8;
            wait(5);
        }
        wait(60);
        for (const canvas of found)
            canvas.paint.disconnect(count);
        compare(String(findChild(subject, "sceneRoot").colorAt(0)) === color, data.reduced, "The colour itself still moves");
        // Two seconds of music. The board's two canvases and the cassette's
        // stripe take a new colour twice a second, everything else never.
        const allowed = data.reduced ? 0 : data.mode === "flap" ? 10 : data.mode === "tape" ? 5 : 0;
        verify(paints <= allowed, found.length + " canvases painted " + paints + " times");
    }
    function test_hiddenScenesStandStill_data() {
        return LayoutSizes.SCENES.map(mode => ({
                    tag: mode
                }));
    }
    function test_hiddenScenesStandStill(data) {
        show(data.tag, {
            vizColorMode: "rainbow"
        });
        const scene = findChild(subject, "sceneRoot");
        verify(scene.running);
        // A closed panel popup keeps its card while the pill's audio goes on.
        subject.visible = false;
        verify(!scene.running);
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: scene,
            signalName: "advanced"
        });
        const colors = String(scene.colorStops), angle = scene.angle, angles = String(scene.angles);
        for (let frame = 0; frame < 5; frame++) {
            backend.frameTimeMs += 34;
            backend.bars = backend.bars.map(value => (value + 90) % 1000);
        }
        compare(spy.count, 0);
        compare(String(scene.colorStops), colors);
        compare(scene.angle, angle);
        compare(String(scene.angles), angles);
        compare(scene.bars.length, 0);
        if (scene.needles) {
            verify(scene.settled, "No timer runs for needles nobody sees");
        }
        subject.visible = true;
        verify(scene.running);
        verify(scene.bars.length > 0);
    }
    function test_hiddenChangesShowUpLater() {
        show("flap", {
            showTimes: false
        });
        wait(100);
        const text = findChild(subject, "flapText");
        const spy = createTemporaryObject(spyComponent, testCase, {
            target: text,
            signalName: "paint"
        });
        subject.visible = false;
        samplePlayer.trackIndex = 1;
        wait(60);
        compare(spy.count, 0, "Nothing paints while hidden");
        subject.visible = true;
        tryVerify(() => spy.count > 0);
    }
    function test_scrollingTitleStopsWhenUnseen() {
        const player = samplePlayer.track;
        samplePlayer.track = "A title that is long enough to scroll through its box";
        show("skyline", {
            marquee: true
        });
        const clock = () => findChild(subject, "marqueeClock");
        verify(clock().running);
        subject.visible = false;
        verify(!clock().running);
        subject.visible = true;
        verify(clock().running);
        show("bigtype", {
            marquee: true
        });
        verify(!clock().running, "Big type draws the title itself");
        samplePlayer.track = Qt.binding(() => samplePlayer.sampleTrack);
        compare(samplePlayer.track, player);
    }
    Component {
        id: spyComponent
        SignalSpy {}
    }
    function test_backendMessageReplacesTheScene() {
        show("skyline");
        backend.backendFailed = true;
        waitForRendering(subject);
        const text = [];
        const collect = item => {
            if (item.visible && item.text === "Broken")
                text.push(item);
            for (const child of item.children)
                collect(child);
        };
        collect(subject);
        compare(text.length, 1, "A silent city must say why");
    }

    function test_bandsCoverEveryBarCount() {
        for (const count of [1, 5, 18, 40]) {
            const levels = SceneDraw.bands([0, 500, 1000, 2000], 1000, count);
            compare(levels.length, count);
            verify(levels.every(level => level >= 0 && level <= 1));
        }
        compare(SceneDraw.bands([], 1000, 3), [0, 0, 0]);
    }
    function test_skylineRisesAndLights() {
        const plan = SceneDraw.buildings(440, 120);
        verify(plan.length >= 8 && plan.length <= 40);
        for (const building of plan) {
            verify(building.x >= 0 && building.x + building.width <= 440);
            verify(building.height + SceneDraw.ROOF <= 121, "Roofs stay in the picture");
            compare(SceneDraw.sink(building, 1), 0);
            verify(SceneDraw.sink(building, 0) > 0);
            compare(SceneDraw.litFloors(building, 0), 0);
            compare(SceneDraw.litFloors(building, 1), building.floors);
        }
        compare(JSON.stringify(SceneDraw.buildings(440, 120)), JSON.stringify(plan), "The city keeps its shape");
        show("skyline");
        const city = findChild(subject, "skylineCity");
        const lit = findChild(city, "litFloors");
        verify(lit.height > 0);
        backend.bars = [0, 0, 0, 0, 0, 0, 0, 0];
        compare(lit.height, 0, "Lights go out in silence");
    }
    function test_sleeveSlidesWithPlayback() {
        show("sleeve", {
            reducedMotion: true
        });
        const record = findChild(subject, "sleeveRecord");
        const art = findChild(subject, "sleeveRecord").parent.children[1];
        verify(record.x + record.width > art.x + art.width + 20, "Playing: the record sticks out");
        subject.isPlaying = false;
        verify(record.x >= art.x && record.x + record.width <= art.x + art.width, "Paused: back in the sleeve");
        subject.isPlaying = true;
        const label = findChild(subject, "recordLabel");
        const angle = label.rotation;
        backend.frameTimeMs += 40;
        backend.frameTimeMs += 40;
        compare(label.rotation, angle, "Reduced motion: no spinning");
        show("sleeve");
        const moving = findChild(subject, "recordLabel");
        const before = moving.rotation;
        backend.frameTimeMs += 40;
        backend.frameTimeMs += 40;
        verify(moving.rotation !== before);
    }
    function test_tapeWindsWithTheSong() {
        const start = SceneDraw.reels(0), end = SceneDraw.reels(1), half = SceneDraw.reels(0.5);
        fuzzyCompare(start[0], end[1], 0.001);
        fuzzyCompare(start[1], end[0], 0.001);
        fuzzyCompare(half[0], half[1], 0.001);
        verify(start[0] > start[1]);
        show("tape");
        compare(findChild(subject, "tapeTitle").text, "A Little Further");
        const left = findChild(subject, "tapePack0"), right = findChild(subject, "tapePack1");
        verify(left.width > right.width, "Early in the song the left reel is fuller");
        subject.isPlaying = false;
        samplePlayer.position = 230;
        tryVerify(() => right.width > left.width);
    }
    function test_needlesSwingAndSettle() {
        const needle = {
            position: 0,
            speed: 0
        };
        let highest = 0;
        for (let i = 0; i < 60; i++) {
            SceneDraw.swing(needle, 0.5, 1 / 60);
            highest = Math.max(highest, needle.position);
        }
        verify(highest > 0.5 && highest < 0.52, "A small overshoot, " + highest);
        fuzzyCompare(needle.position, 0.5, 0.005);
        compare(SceneDraw.swing({
            position: 0.2,
            speed: 0
        }, 0.2, 5).position, 0.2);
        const quietLeft = Array.from({
            length: 32
        }, (_, i) => [i % 2 ? 0.02 : -0.02, i % 2 ? 0.5 : -0.5]);
        const sides = SceneDraw.channelLevels(quietLeft, [], 1000);
        verify(sides[0] < sides[1]);
        const mono = SceneDraw.channelLevels([], [500, 500], 1000);
        compare(mono[0], mono[1], "Without stereo both follow the spectrum");
        show("needles", {
            reducedMotion: true
        });
        backend.stereoSamples = quietLeft;
        verify(findChild(subject, "meterNeedle0").rotation < findChild(subject, "meterNeedle1").rotation);
    }
    function test_bigTypeLines_data() {
        return [
            {
                tag: "two words",
                title: "SLOW TIDE",
                aspect: 2,
                lines: 2
            },
            {
                tag: "wide",
                title: "SLOW TIDE",
                aspect: 8,
                lines: 1
            },
            {
                tag: "empty",
                title: "",
                aspect: 2,
                lines: 0
            }
        ];
    }
    function test_bigTypeLines(data) {
        compare(SceneDraw.bigLines(data.title, data.aspect).length, data.lines);
    }
    function test_bigTypeKeepsScriptsTogether() {
        compare(SceneDraw.letters("AB").length, 2);
        compare(SceneDraw.letters("e\u0301a").length, 2, "Accents stay on their letter");
        compare(SceneDraw.letters("سلام").length, 1, "Joined scripts stay whole");
        const long = SceneDraw.bigLines("ONE TWO THREE FOUR FIVE SIX SEVEN EIGHT NINE TEN ELEVEN TWELVE", 2);
        verify(long.length <= 4);
        verify(long[long.length - 1].endsWith("…"));
    }
    function test_bigTypeFillsTheCard() {
        show("bigtype");
        const stage = findChild(subject, "bigTitle");
        const letters = [];
        const collect = item => {
            if (item.objectName === "bigLetter")
                letters.push(item);
            for (const child of item.children)
                collect(child);
        };
        collect(stage);
        compare(letters.map(letter => letter.text).join("").replace(/ /g, ""), "ALITTLEFURTHER");
        for (const letter of letters) {
            const at = letter.mapToItem(stage, 0, 0);
            verify(at.x >= -1 && at.x + letter.width <= stage.width + 1);
        }
    }
    function test_flapTexts() {
        const rows = SceneDraw.flapText("A title that needs two lines", "Artist", "Album", 20);
        compare(rows.length, 3);
        verify(rows.every(row => row.length === 20));
        compare(rows[0].join("").trim(), "A TITLE THAT NEEDS");
        compare(rows[1].join("").trim(), "TWO LINES");
        compare(rows[2].join("").trim(), "ARTIST");
        compare(SceneDraw.flapText("Slow Tide", "Artist", "Album", 20)[2].join("").trim(), "ALBUM");
        compare(SceneDraw.row("ABCDEFGHIJKLMNOPQRSTUVWXYZ", 20)[19], "…");
        const times = SceneDraw.flapTimes("1:31 – 3:58", "Music", 20);
        compare(times.length, 20);
        verify(times.join("").endsWith("MUSIC"));
        compare(SceneDraw.flapTimes("1:31 – 3:58", "A player with a long name", 20).join("").trim(), "1:31 – 3:58");
        const turns = SceneDraw.flapTurns(["A", "B"], ["A", "C"]);
        compare(turns[0], 0, "Unchanged letters stay put");
        verify(turns[1] > 0);
    }
    function test_flapsTurnOnlyOnTrackChange() {
        show("flap");
        const board = findChild(subject, "flapBoard").parent.parent.parent;
        verify(!board.flipping, "The first track is already on the board");
        samplePlayer.trackIndex = 1;
        tryVerify(() => board.flipping);
        tryVerify(() => !board.flipping, 4000);
        samplePlayer.position = 95;
        verify(!board.flipping, "Time passes without flipping letters");
        show("flap", {
            reducedMotion: true
        });
        samplePlayer.trackIndex = 2;
        verify(!board.flipping, "Reduced motion changes the letters at once");
    }
}
