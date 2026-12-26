import QtQuick
import QtTest
import "../package/contents/ui"
import "../hyprland/Configuration.js" as Configuration
import "../package/contents/code/Layouts.js" as LayoutSizes

TestCase {
    id: testCase
    name: "VisualizerView"
    when: windowShown
    visible: true
    width: 400
    height: 140
    property var defaults
    property var subject
    property var player
    property var volumeCommands: []

    function initTestCase() {
        const request = new XMLHttpRequest();
        request.open("GET", Qt.resolvedUrl("../package/contents/config/main.xml"), false);
        request.send();
        defaults = Configuration.defaults(request.responseText);
        compare(defaults.numBars, 24);
        compare(defaults.artBgBlur, 0.22);
        compare(defaults.showMpris, true);
        compare(defaults.customColor, "#a855f7");
    }
    QtObject {
        id: backend
        property var bars: [300, 700, 900, 400]
        property real frameTimeMs: 0
        property real bass: 0
        property int numBars: 4
        property real maxRange: 1000
        property bool hasAudio: true
        property bool backendFailed: false
        property bool plasmoidVisible: true
        property string backendCode: ""
        property string backendMessage: ""
        property string backendAction: ""
        property string backendHint: ""
    }
    Component {
        id: volumeCommandComponent
        Item {
            property var connectedSources: []
            signal newData(string source, var data)
            function connectSource(source) {
                testCase.volumeCommands.push(source);
                connectedSources = connectedSources.concat([source]);
            }
            function disconnectSource(source) {
                connectedSources = connectedSources.filter(value => value !== source);
            }
        }
    }
    Component {
        id: playerComponent
        QtObject {
            property string artist: "Artist"
            property string track: "Track"
            property string artUrl: ""
            property string desktopEntry: ""
            property real length: 180
            property real position: 60
            property bool canSeek: true
            property bool canGoPrevious: true
            property bool canGoNext: true
            property bool positionSupported: true
            property bool shuffle: false
            property int loopState: 0
            property string album: "Album"
            property string identity: "Spotify"
            property var metadata: undefined
            property real volume: 0.5
            property int previousCalls: 0
            property int playCalls: 0
            property int nextCalls: 0
            function previous() {
                previousCalls++;
            }
            function togglePlaying() {
                playCalls++;
            }
            function next() {
                nextCalls++;
            }
        }
    }
    Component {
        id: viewComponent
        VisualizerView {
            width: 360
            height: 104
            visualizer: backend
            positionUnitsPerSecond: 1
            fallbackIcon: Component {
                Item {}
            }
        }
    }
    Component {
        id: detailsComponent
        TrackDetails {}
    }
    Component {
        id: lyricsComponent
        LyricsSource {}
    }
    function init() {
        volumeCommands = [];
        backend.bass = 0;
        testCase.width = 400;
        testCase.height = 140;
        player = createTemporaryObject(playerComponent, this);
        subject = createTemporaryObject(viewComponent, this, {
            configuration: Object.assign({}, defaults),
            player: player
        });
        verify(subject !== null);
        waitForRendering(subject);
    }
    Component {
        id: hostContextMenu
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            property int menuRequests: 0
            onPressed: menuRequests++
        }
    }
    function test_hideWhenPaused() {
        subject.isPlaying = true;
        verify(subject.shouldShow);
        subject.isPlaying = false;
        wait(1700);
        verify(subject.shouldShow, "A paused widget stays by default");
        subject.configuration = Object.assign({}, defaults, {
            hideWhenPaused: true
        });
        verify(!subject.shouldShow, "Already paused: hidden at once");
        verify(!findChild(subject, "volumeWheel").enabled);
        subject.isPlaying = true;
        verify(subject.shouldShow, "Playing brings it back at once");
        subject.isPlaying = false;
        wait(300);
        verify(subject.shouldShow, "A short gap between tracks does not blink");
        subject.isPlaying = true;
        wait(1700);
        verify(subject.shouldShow);
        subject.isPlaying = false;
        tryCompare(subject, "shouldShow", false, 3000);
        // An open popup keeps it, but does not bring a hidden one back.
        subject.keepShown = true;
        verify(!subject.shouldShow);
        subject.isPlaying = true;
        subject.isPlaying = false;
        wait(1700);
        verify(subject.shouldShow);
        subject.keepShown = false;
        tryCompare(subject, "shouldShow", false, 3000);
        // Without a player "Keep visible" decides, as before.
        subject.player = null;
        verify(!subject.shouldShow);
        subject.configuration = Object.assign({}, defaults, {
            hideWhenPaused: true,
            alwaysVisible: true
        });
        verify(subject.shouldShow);
    }
    function test_pointerKeepsPausedWidget() {
        subject.configuration = Object.assign({}, defaults, {
            hideWhenPaused: true
        });
        subject.isPlaying = true;
        mouseMove(subject, 40, 40);
        tryCompare(subject, "cardHovered", true);
        subject.isPlaying = false;
        wait(1700);
        verify(subject.shouldShow, "Its play button stays within reach");
        mouseMove(testCase, testCase.width - 1, testCase.height - 1);
        tryCompare(subject, "cardHovered", false);
        tryCompare(subject, "shouldShow", false, 3000);
        mouseMove(subject, 40, 40);
        tryCompare(subject, "cardHovered", true);
        verify(!subject.shouldShow, "Hovering the empty spot does not reveal it");
        verify(!subject.detailsVisible);
    }
    function test_pillScrollsOnlyOverflowingText() {
        backend.frameTimeMs = 0;
        subject.presentation = "pill";
        subject.configuration = Object.assign({}, defaults, {
            marquee: true,
            pillMaxWidth: 220,
            pillControls: "all"
        });
        player.track = "A very long song title that cannot possibly fit in this panel pill";
        verify(waitForRendering(subject));
        const row = findChild(subject, "pillTextRow");
        const viewport = findChild(subject, "pillTextViewport");
        const initialWidth = subject.implicitWidth;
        backend.frameTimeMs = 5000;
        verify(row.x < 0);
        verify(viewport.clip);
        compare(subject.implicitWidth, initialWidth);
        mouseClick(findChild(subject, "pillNextArea"));
        compare(player.nextCalls, 1);
        subject.configuration = Object.assign({}, subject.configuration, {
            reducedMotion: true
        });
        compare(row.x, 0);
        subject.configuration = Object.assign({}, subject.configuration, {
            reducedMotion: false,
            marquee: false
        });
        compare(row.x, 0);
        subject.configuration = Object.assign({}, subject.configuration, {
            marquee: true,
            pillContent: "title"
        });
        player.track = "Short";
        verify(waitForRendering(subject));
        backend.frameTimeMs = 9000;
        compare(row.x, 0);
    }
    function test_rightClickReachesHost_data() {
        return ["pill", "pillicon", "classic"].map(layout => ({
                    tag: layout,
                    layout: layout
                }));
    }
    function test_rightClickReachesHost(data) {
        const host = createTemporaryObject(hostContextMenu, testCase);
        subject.parent = host;
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: data.layout,
            hoverDetails: "flip"
        });
        verify(waitForRendering(subject));
        const target = data.layout === "classic" ? findChild(subject, "titleViewport") : subject;
        mouseClick(target, target.width / 2, target.height / 2, Qt.RightButton);
        compare(host.menuRequests, 1, "Plasma must receive the right-click for its applet menu");
        compare(subject.detailsOpen, false);
    }
    function test_sharedColourModeReachesProgressAndControls_data() {
        return [0, 1, 2, 3, 4, 5, 6, 7, 8, 10].map(style => ({
                    tag: "progress-" + style,
                    style: style
                }));
    }
    function test_sharedColourModeReachesProgressAndControls(data) {
        failOnWarning(/ReferenceError|TypeError|undefined/);
        subject.configuration = Object.assign({}, defaults, {
            progressBarStyle: data.style,
            progressColorSource: "visualizer",
            controlsColorSource: "visualizer",
            vizColorMode: "rainbow",
            showArtThumb: true,
            showSkipButtons: true,
            reducedMotion: false
        });
        backend.frameTimeMs = 1000;
        verify(waitForRendering(subject));
        compare(subject.progressColors.length, 6);
        verify(Qt.colorEqual(subject.controlColor, subject.progressColors[0]));
        verify(Qt.colorEqual(subject.pgStartColor, subject.progressColors[0]));
        const initial = subject.controlColor.toString();
        backend.frameTimeMs = 2500;
        verify(waitForRendering(subject));
        verify(subject.controlColor.toString() !== initial, "Rainbow animates controls and progress together");
        subject.configuration = Object.assign({}, subject.configuration, {
            reducedMotion: true
        });
        const still = subject.controlColor.toString();
        backend.frameTimeMs = 3500;
        compare(subject.controlColor.toString(), still, "Reduced motion freezes shared rainbow colours");
        subject.configuration = Object.assign({}, subject.configuration, {
            progressColorSource: "custom",
            customProgressColor: "#123456",
            controlsColorSource: "legacy"
        });
        verify(Qt.colorEqual(subject.progressWaveColor, "#123456"));
        verify(Qt.colorEqual(subject.controlColor, "#ffffff"));
    }
    function test_progressWheelSeeksWithoutChangingVolume() {
        subject.configuration = Object.assign({}, defaults, {
            scrollVolume: true,
            seekGestures: true,
            wheelSeekSeconds: 5
        });
        const seek = findChild(subject, "pbArea");
        const volume = player.volume, position = player.position;
        mouseWheel(seek, seek.width / 2, seek.height / 2, 0, 120);
        compare(player.volume, volume);
        compare(player.position, position + 5 * findChild(subject, "positionClock").unitsPerSecond);
    }
    function test_controlsAndSeeking() {
        mouseClick(findChild(subject, "prevArea"));
        mouseClick(findChild(subject, "playArea"));
        mouseClick(findChild(subject, "nextArea"));
        compare(player.previousCalls, 1);
        compare(player.playCalls, 1);
        compare(player.nextCalls, 1);
        const seek = findChild(subject, "pbArea");
        mouseClick(seek, seek.width / 2, seek.height / 2);
        verify(Math.abs(player.position - 90) < 2);
        player.canSeek = false;
        mouseClick(seek, seek.width / 4, seek.height / 2);
        verify(Math.abs(player.position - 90) < 2);
    }

    function test_unavailableSkipControls() {
        const previous = findChild(subject, "prevArea");
        const next = findChild(subject, "nextArea");
        player.canGoPrevious = false;
        player.canGoNext = false;
        compare(previous.enabled, false);
        compare(next.enabled, false);
        compare(previous.parent.opacity, 0.25);
        compare(next.parent.opacity, 0.25);
        player.canGoPrevious = true;
        player.canGoNext = true;
        compare(previous.enabled, true);
        compare(next.enabled, true);
    }

    function test_browserIconLoadsFromSiteWhileCacheStarts() {
        player.identity = "Mozilla Zen";
        player.desktopEntry = "zen";
        player.metadata = {
            "xesam:url": "https://www.youtube.com/watch?v=abc"
        };
        subject.configuration = Object.assign({}, defaults, {
            showSource: true
        });
        compare(subject.sourceHost, "www.youtube.com");
        compare(subject.faviconUrl, "https://www.youtube.com/favicon.ico");
    }

    function test_progressUsesAudioFramesWithSlowFallback() {
        subject.isPlaying = true;
        const clock = findChild(subject, "positionClock");
        compare(clock.updateInterval, 1000);
        const before = clock.displayedPosition;
        wait(150);
        compare(clock.displayedPosition, before, "No independent 20 Hz progress ticker");
        backend.frameTimeMs = Date.now();
        verify(clock.displayedPosition > before, "A fresh waveform frame advances playback");
        subject.visible = false;
        const hidden = clock.displayedPosition;
        wait(50);
        backend.frameTimeMs = Date.now();
        compare(clock.displayedPosition, hidden, "Hidden views do not tick on audio frames");
    }
    function test_coveredViewPausesPlaybackClock() {
        subject.isPlaying = true;
        const clock = findChild(subject, "positionClock");
        verify(clock.active && clock.ticking);
        backend.plasmoidVisible = false;
        verify(!clock.active && !clock.ticking);
        const covered = clock.displayedPosition;
        wait(50);
        backend.frameTimeMs = Date.now();
        compare(clock.displayedPosition, covered, "Covered views ignore audio frames");
        backend.plasmoidVisible = true;
        verify(clock.active && clock.ticking);
        verify(clock.displayedPosition > covered, "Uncovering catches up playback");
    }
    function test_styles_data() {
        return [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map(style => ({
                    tag: "progress-" + style,
                    style: style
                }));
    }
    function test_styles(data) {
        subject.configuration = Object.assign({}, defaults, {
            progressBarStyle: data.style,
            showBg: true
        });
        waitForRendering(subject);
        const clock = findChild(subject, "positionClock");
        compare(clock.elapsedText, "1:00");
        compare(clock.totalText, "3:00");
        verify(grabImage(subject).width > 0);
    }
    function test_timeLabelsAndFormat() {
        const bar = findChild(subject, "progressBar");
        compare(bar.implicitHeight, 18);
        compare(findChild(subject, "totalTimeLabel").text, "3:00");
        subject.configuration = Object.assign({}, defaults, {
            timeFormat: "remaining"
        });
        compare(findChild(subject, "totalTimeLabel").text, "-2:00");
        subject.configuration = Object.assign({}, defaults, {
            showTimes: false
        });
        compare(bar.implicitHeight, 9);
        verify(!findChild(subject, "elapsedTimeLabel").visible);
        verify(!findChild(subject, "totalTimeLabel").visible);
        // Time only keeps its labels even with time labels switched off.
        subject.configuration = Object.assign({}, defaults, {
            showTimes: false,
            progressBarStyle: 9
        });
        compare(bar.implicitHeight, 12);
        verify(findChild(subject, "timeOnlyRow").visible);
        compare(findChild(subject, "timeOnlyElapsed").text, "1:00");
        compare(findChild(subject, "timeOnlyTotal").text, "3:00");
    }

    function test_textEdgeReachesTrackTextAndTimes_data() {
        return [
            {
                tag: "none",
                value: "none",
                style: Text.Normal
            },
            {
                tag: "outline",
                value: "outline",
                style: Text.Outline
            },
            {
                tag: "shadow",
                value: "shadow",
                style: Text.Raised
            },
            {
                tag: "frosted",
                value: "frosted",
                style: Text.Raised
            }
        ];
    }
    function test_textEdgeReachesTrackTextAndTimes(data) {
        subject.configuration = Object.assign({}, defaults, {
            showSource: true,
            textStyle: data.value,
            textStyleAutoColor: false,
            textStyleColor: "#123456"
        });
        compare(defaults.textStyle, "none");
        compare(defaults.textStyleAutoColor, true);
        compare(findChild(subject, "textPanel").visible, data.value === "frosted");
        for (const name of ["artistLine", "sourceChip", "elapsedTimeLabel", "totalTimeLabel"]) {
            const label = findChild(subject, name);
            compare(label.style, data.style, name);
            if (data.style !== Text.Normal)
                compare(String(label.styleColor), "#99123456", name);
        }
        subject.configuration = Object.assign({}, subject.configuration, {
            layoutMode: "pill"
        });
        compare(findChild(subject, "pillPrimary").style, data.style);
    }

    // Automatic contrasts with the text: dark behind light ink, light behind
    // dark ink, so a dark edge never thickens dark letters.
    function test_automaticEdgeContrastsWithTheText() {
        subject.configuration = Object.assign({}, defaults, {
            textStyle: "shadow",
            useSystemText: false,
            customTextColor: "#f2f2f2"
        });
        compare(String(subject.textEdgeColor), "#101318");
        subject.configuration = Object.assign({}, subject.configuration, {
            customTextColor: "#2e333a"
        });
        compare(String(subject.textEdgeColor), "#f4f6f8");
        compare(String(subject.lyricsEdgeColor), "#f4f6f8");
    }

    // Frosted pads the track text onto a panel that hugs it.
    function test_frostedPanelHugsThePaddedText() {
        const texts = findChild(subject, "layoutTexts");
        const plainHeight = texts.implicitHeight;
        subject.configuration = Object.assign({}, defaults, {
            textStyle: "frosted"
        });
        const panel = findChild(subject, "textPanel");
        verify(panel.visible);
        compare(texts.implicitHeight, plainHeight + 16);
        verify(panel.width <= texts.width);
        compare(panel.height, texts.height);
    }

    function test_squiggleSettlesWhenPausedOrReduced() {
        subject.configuration = Object.assign({}, defaults, {
            progressBarStyle: 5
        });
        const seek = findChild(subject, "lineSeek");
        verify(seek.visible);
        compare(seek.amplitude, 0);
        subject.isPlaying = true;
        tryCompare(seek, "amplitude", 2.2);
        subject.configuration = Object.assign({}, defaults, {
            progressBarStyle: 5,
            reducedMotion: true
        });
        tryCompare(seek, "amplitude", 0);
        compare(seek.phase, 0, "A flat squiggle does not repaint on audio frames");
    }

    function test_coverRingSeeksAndPreservesCoverClick_data() {
        return [
            {
                tag: "rounded-seconds",
                shape: "rounded",
                length: 180
            },
            {
                tag: "circle-seconds",
                shape: "circle",
                length: 180
            },
            {
                tag: "rounded-microseconds",
                shape: "rounded",
                length: 180000000
            },
            {
                tag: "circle-microseconds",
                shape: "circle",
                length: 180000000
            }
        ];
    }
    function test_coverRingSeeksAndPreservesCoverClick(data) {
        subject.configuration = Object.assign({}, defaults, {
            progressBarStyle: 10,
            artShape: data.shape,
            artClick: "zoom"
        });
        player.length = data.length;
        player.artUrl = Qt.resolvedUrl("../package/icon.png").toString();
        tryCompare(findChild(subject, "classicArt"), "coverReady", true);
        verify(grabImage(subject).width > 0);
        const ring = findChild(subject, "coverRing");
        for (const point of [[ring.width - 1, ring.height / 2, 0.25], [ring.width / 2, ring.height - 1, 0.5], [1, ring.height / 2, 0.75], [ring.width / 2, 1, 0]]) {
            mouseMove(ring, point[0], point[1]);
            mouseClick(ring, point[0], point[1]);
            fuzzyCompare(player.position, point[2] * data.length, 0.01);
            fuzzyCompare(ring.progress, point[2], 0.001);
            verify(!subject.zoomOpen, "Ring clicks must not activate the cover");
        }
        player.canSeek = false;
        mouseClick(ring, ring.width - 1, ring.height / 2);
        compare(player.position, 0);
        player.canSeek = true;
        player.positionSupported = false;
        mouseClick(ring, ring.width - 1, ring.height / 2);
        compare(player.position, 0);
        player.positionSupported = true;
        mouseClick(ring, ring.width / 2, ring.height / 2);
        verify(subject.zoomOpen, "Clicks through the ring centre retain the cover action");
        compare(player.position, 0);
    }

    function test_coverRingReplacesBar_data() {
        return [
            {
                tag: "classic"
            },
            {
                tag: "inline"
            }
        ];
    }
    function test_coverRingReplacesBar(data) {
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: data.tag,
            progressBarStyle: 10,
            showTimes: false
        });
        const bar = findChild(subject, "progressBar");
        const ring = findChild(subject, "coverRing");
        verify(!bar.visible, "The ring shows progress instead of the bar");
        verify(ring.visible);
        fuzzyCompare(ring.progress, 1 / 3, 0.01);
        if (data.tag === "classic")
            verify(ring.parent.width <= 66, "The cover shrinks to make room for the ring");
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: data.tag,
            progressBarStyle: 10,
            showTimes: true,
            timeFormat: "remaining"
        });
        verify(bar.visible, "The ring can also display time labels");
        compare(bar.style, 9);
        verify(findChild(bar, "timeOnlyRow").visible);
        compare(findChild(bar, "timeOnlyTotal").text, "-2:00");
        verify(ring.visible);
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: data.tag,
            progressBarStyle: 10,
            showArtThumb: false
        });
        verify(!ring.visible);
        verify(bar.visible);
        compare(bar.style, 0, "Without a cover the ring falls back to the default bar");
    }

    function test_visualizerOnly_data() {
        return [true, false].map(show => ({
                    tag: String(show),
                    showMpris: show
                }));
    }
    function test_visualizerOnly(data) {
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: "visualizer",
            showMpris: data.showMpris,
            showBg: true,
            artBg: true,
            showLyrics: true,
            hoverDetails: "flip",
            scrollVolume: true,
            idleText: true,
            alwaysVisible: true,
            visualizerType: 16
        });
        compare(subject.layoutMode, "visualizer");
        compare(LayoutSizes.size(subject.configuration), [360, 200]);
        compare(subject.implicitWidth, 360);
        compare(subject.implicitHeight, 200);
        subject.width = 600;
        subject.height = 300;
        waitForRendering(subject);
        const wave = findChild(subject, "visualizerOnlyWave");
        verify(wave !== null && wave.visible);
        compare(wave.width, 600);
        compare(wave.height, 300);
        compare(wave.visualizerType, 16);
        compare(findChild(subject, "progressBar"), null);
        compare(findChild(subject, "layoutTexts"), null);
        compare(findChild(subject, "playArea"), null);
        verify(!findChild(subject, "cardSurface").visible);
        verify(!findChild(subject, "volumeWheel").enabled);
        verify(!subject.lyricsEnabled);
        verify(!subject.flipEnabled);
        compare(subject.detailsMode, "off");
        subject.player = null;
        verify(subject.shouldShow);
        verify(wave.visible);
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: "classic"
        });
        compare(subject.layoutMode, "classic");
        tryVerify(() => findChild(subject, "visualizerOnlyWave") === null);
        verify(findChild(subject, "progressBar") !== null);
    }

    function test_layouts_data() {
        return [].concat(...["classic", "mirrored", "inline", "hero", "stacked", "poster", "strip", "orbit", "skyline", "sleeve", "tape", "needles", "bigtype", "flap"].map(mode => [
                {
                    tag: mode + "-card",
                    mode: mode,
                    bg: true
                },
                {
                    tag: mode + "-bare",
                    mode: mode,
                    bg: false
                }
            ]));
    }
    function test_layouts(data) {
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: data.mode,
            showBg: data.bg
        });
        const size = LayoutSizes.size(subject.configuration);
        compare(subject.implicitWidth, size[0]);
        compare(subject.implicitHeight, size[1]);
        subject.width = size[0];
        subject.height = size[1];
        waitForRendering(subject);
        // The HTML slim strip has no progress bar.
        const bar = findChild(subject, "progressBar");
        if (data.mode === "strip")
            compare(bar, null);
        else {
            const end = bar?.mapToItem(subject, bar.width, bar.height);
            verify(bar !== null && bar.visible && bar.width > 60 && end.x <= subject.width + 1 && end.y <= subject.height + 1, "progress bar laid out");
        }
        const play = findChild(subject, "playArea");
        verify(play !== null && play.visible && play.width > 0, "dock laid out");
        const wave = findChild(subject, ({
                poster: "posterTexture",
                orbit: "orbitCanvas",
                skyline: "skylineCity",
                sleeve: "sleeveRecord",
                needles: "needlesStage",
                bigtype: "bigTitle",
                flap: "flapBoard"
            })[data.mode] ?? "canvasLoader");
        verify(wave !== null && wave.width > 60 && wave.height >= 20, "wave laid out");
    }
    function test_orbitSparksAreBoundedAndStop() {
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: "orbit",
            orbitStyle: "sparks"
        });
        subject.width = 250;
        subject.height = 332;
        backend.bars = [1000, 1000, 1000, 1000];
        const orbit = findChild(subject, "orbitCanvas");
        verify(orbit !== null);
        for (let i = 0; i < 60; i++)
            backend.frameTimeMs += 33;
        verify(orbit.particles.length > 0, "Loud audio spawns sparks");
        verify(orbit.particles.length <= 32, "Sparks stay within the uniform budget");
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: "orbit",
            orbitStyle: "sparks",
            reducedMotion: true
        });
        compare(orbit.particles.length, 0, "Reduced motion removes sparks");
        backend.bars = [300, 700, 900, 400];
    }
    function test_artworkShapes_data() {
        return [["sharp", w => 2], ["rounded", w => 10], ["squircle", w => w * 0.3], ["circle", w => w / 2], ["vinyl", w => w / 2], ["cd", w => w / 2]].map(row => ({
                    tag: row[0],
                    shape: row[0],
                    radius: row[1]
                }));
    }
    function test_artworkShapes(data) {
        subject.configuration = Object.assign({}, defaults, {
            artShape: data.shape,
            artFallback: "letters"
        });
        const art = findChild(subject, "classicArt");
        verify(art !== null && art.width > 0);
        fuzzyCompare(art.cornerRadius, data.radius(art.width), 0.01);
        verify(art.showFallbackArt, "Without a cover the initials placeholder is used");
        compare(art.initials("Track name here"), "TN");
    }
    function test_cdArtworkHidesPlayerIcon() {
        subject.configuration = Object.assign({}, defaults, {
            artShape: "cd"
        });
        const art = findChild(subject, "classicArt");
        const fallback = findChild(art, "artFallbackIcon");
        verify(fallback.visible);
        player.artUrl = Qt.resolvedUrl("fixtures/cover-red-blue.ppm").toString();
        tryVerify(() => art.coverReady);
        verify(!fallback.visible, "The player icon must not show through the CD cover print");
        player.artUrl = "";
    }
    function test_vinylSpinsOnAudioFramesOnly() {
        subject.configuration = Object.assign({}, defaults, {
            artShape: "vinyl"
        });
        player.artUrl = Qt.resolvedUrl("fixtures/cover-red-blue.ppm").toString();
        const art = findChild(subject, "classicArt");
        tryVerify(() => art.coverReady);
        subject.isPlaying = true;
        backend.frameTimeMs = 1000;
        backend.frameTimeMs = 1200;
        verify(art.spinAngle > 5, "Vinyl turns with audio frames");
        const angle = art.spinAngle;
        subject.isPlaying = false;
        backend.frameTimeMs = 1400;
        compare(art.spinAngle, angle, "A paused record stops");
        subject.isPlaying = true;
        art.visible = false;
        backend.frameTimeMs = 1600;
        backend.frameTimeMs = 1800;
        compare(art.spinAngle, angle, "Hidden artwork must not spin");
        art.visible = true;
        backend.frameTimeMs = 2000;
        compare(art.spinAngle, angle, "Resuming must not catch up hidden time");
        backend.frameTimeMs = 2200;
        verify(art.spinAngle > angle);
        for (const shape of ["rounded", "sharp", "squircle", "circle"]) {
            subject.configuration = Object.assign({}, defaults, {
                artShape: shape
            });
            compare(findChild(art, "artFace").rotation, 0, "Switching away from a disc restores an upright cover");
        }
        player.artUrl = "";
    }
    function test_dockStylesAndToggles() {
        subject.configuration = Object.assign({}, defaults, {
            showSkipButtons: false,
            showShuffleRepeat: true,
            dockStyle: "accent"
        });
        // Let the row lay out the newly shown buttons before clicking them.
        waitForRendering(subject);
        verify(!findChild(subject, "prevArea").parent.visible);
        verify(!findChild(subject, "nextArea").parent.visible);
        const shuffle = findChild(subject, "shuffleArea");
        const repeat = findChild(subject, "repeatArea");
        verify(shuffle.visible && repeat.visible);
        mouseClick(shuffle);
        compare(player.shuffle, true);
        mouseClick(repeat);
        compare(player.loopState, 2, "Repeat cycles to the playlist");
        subject.configuration = Object.assign({}, defaults, {
            controlsOnHover: true
        });
        mouseMove(testCase, 395, 135);
        tryCompare(findChild(subject, "playArea").parent.parent.parent, "opacity", 0);
    }
    function test_coverClickZoom() {
        subject.configuration = Object.assign({}, defaults, {
            artClick: "zoom"
        });
        player.artUrl = Qt.resolvedUrl("fixtures/cover-red-blue.ppm").toString();
        const art = findChild(subject, "classicArt");
        tryVerify(() => art.coverReady);
        mouseClick(findChild(subject, "artClickArea"));
        verify(subject.zoomOpen);
        const zoom = findChild(subject, "artZoom");
        tryVerify(() => zoom.visible);
        verify(zoom.width > subject.width, "Lightbox is larger than the card");
        const closeArea = findChild(subject, "artZoomArea");
        waitForRendering(closeArea);
        mouseClick(closeArea, 8, 8);
        tryCompare(subject, "zoomOpen", false);
        player.artUrl = "";
    }
    function test_trackInfoLines() {
        let switches = 0;
        subject.playerCount = 3;
        subject.switchPlayer = () => switches++;
        subject.configuration = Object.assign({}, defaults, {
            showAlbum: true,
            showSource: true,
            showPlayerSwitch: true
        });
        waitForRendering(subject);
        compare(findChild(subject, "albumLine").text, "Album");
        verify(findChild(subject, "albumLine").visible);
        compare(findChild(subject, "sourceChip").text, "SPOTIFY");
        compare(findChild(subject, "playerSwitchLabel").text, "3 ▾");
        mouseClick(findChild(subject, "playerSwitchArea"));
        compare(switches, 1);
        verify(!findChild(subject, "lyricLine").visible, "No lyrics without the opt-in");
    }
    function test_extendedDetailsAndOnlineConsent() {
        compare(defaults.onlineTrackInfo, false);
        player.metadata = {
            "xesam:albumArtist": ["Album Artist"],
            "xesam:composer": ["Composer"],
            "xesam:discNumber": 2,
            "xesam:audioBPM": 120,
            "xesam:contentCreated": "2001-02-03"
        };
        subject.configuration = Object.assign({}, defaults, {
            hoverDetails: "tooltip",
            detailFields: ["albumArtist", "composer", "disc", "bpm", "date", "releaseType", "summary"]
        });
        const details = createTemporaryObject(detailsComponent, testCase, {
            view: subject,
            x: 400
        });
        const lookup = findChild(details, "trackDetailsLookup");
        compare(lookup.active, false);
        compare(lookup.command, "");
        compare(details.rows.map(row => row[1]), ["Album Artist", "Composer", "2", "120", "2001-02-03"]);
        subject.configuration = Object.assign({}, subject.configuration, {
            onlineTrackInfo: true
        });
        mouseMove(subject, 20, 20);
        tryCompare(lookup, "active", true);
        lookup.result = {
            releaseType: "Album",
            summary: "An artist summary",
            releaseDate: "1999-01-01"
        };
        compare(details.rows[4][1], "2001-02-03");
        compare(details.rows[5][1], "Album");
        compare(details.showSummary, true);
        subject.configuration = Object.assign({}, subject.configuration, {
            onlineTrackInfo: false
        });
        compare(lookup.active, false);
        compare(lookup.result, {});
        compare(details.showSummary, false);
        compare(details.rows.length, 5);
        subject.configuration = Object.assign({}, subject.configuration, {
            onlineTrackInfo: true
        });
        details.mode = "back";
        compare(lookup.active, false, "A closed flip card must not look up metadata");
        details.visible = false;
        compare(lookup.active, false);
    }
    function test_lookupUsesBridgeMetadataAndClearsRecordingChoice() {
        player.artist = "";
        player.album = "";
        player.metadata = {
            "xesam:artist": ["Bridge artist"],
            "xesam:album": "Bridge album"
        };
        subject.configuration = Object.assign({}, defaults, {
            appleTrackInfo: true
        });
        const details = createTemporaryObject(detailsComponent, testCase, {
            view: subject,
            x: 400
        });
        const lookup = findChild(details, "trackDetailsLookup");
        compare(lookup.payload.artist, "Bridge artist");
        compare(lookup.payload.album, "Bridge album");
        compare(lookup.payload.duration, 180);
        compare(lookup.payload.apple, true);
        compare(lookup.active, false, "Apple fallback requires the master online switch");
        details.selectedRecordingId = "chosen-recording";
        compare(lookup.payload.recordingId, "chosen-recording");
        player.track = "Another song";
        compare(details.selectedRecordingId, "");
        compare(lookup.payload.recordingId, "");
    }
    function test_detailsSectionsAndScrolling() {
        failOnWarning(/TypeError|ReferenceError|Binding loop/);
        testCase.height = 500;
        subject.samplePlayback = true;
        player.metadata = {
            "xesam:composer": ["Hiroaki Tsutsumi"],
            "xesam:audioBPM": 124
        };
        subject.configuration = Object.assign({}, defaults, {
            detailFields: ["album", "genre", "length", "composer", "producers", "performers", "label", "date", "format", "player", "volume", "summary"]
        });
        const details = createTemporaryObject(detailsComponent, testCase, {
            view: subject,
            mode: "drawer",
            width: 380,
            height: 360
        });
        const lookup = findChild(details, "trackDetailsLookup");
        lookup.result = {
            genres: ["Soundtrack"],
            producers: "Example producer",
            performers: "Example performer (piano, synthesizer)",
            label: "Example Records",
            releaseDate: "2025-07-01",
            summary: "A sample artist summary to check the expanded details panel. Catalog credits appear here only when a recording can be matched reliably."
        };
        compare(details.sections.map(section => section.title), ["Song", "Credits", "Release", "Playback"]);
        verify(!details.rows.some(row => row[0] === "Volume"));
        verify(waitForRendering(details));
        const scroll = findChild(details, "trackInfoScroll");
        verify(scroll.contentHeight > scroll.height);
        grabImage(details).save("/tmp/track-info-drawer.png");
        details.mode = "tooltip";
        details.width = details.implicitWidth;
        details.height = details.implicitHeight;
        verify(details.height <= 300);
        verify(waitForRendering(details));
        grabImage(details).save("/tmp/track-info-tooltip.png");
        details.mode = "back";
        details.width = 360;
        details.height = 104;
        verify(waitForRendering(details));
        verify(scroll.contentHeight > scroll.height);
        grabImage(details).save("/tmp/track-info-flip.png");
        scroll.contentItem.contentY = 40;
        player.track = "Next song";
        compare(scroll.contentItem.contentY, 0, "A new song opens at its header");
        lookup.status = "empty";
        lookup.result = {
            reason: "not-found"
        };
        verify(details.rows.some(row => row[0] === "Length"));
        verify(details.rows.some(row => row[0] === "Source"));
    }
    function test_detailRowsSkipMissingData() {
        subject.configuration = Object.assign({}, defaults, {
            detailFields: ["album", "genre", "format", "player", "length", "volume"]
        });
        const details = createTemporaryObject(detailsComponent, testCase, {
            view: subject
        });
        compare(details.rows.map(row => row[0]), ["Album", "Source", "Length"]);
        compare(details.rows[2][1], "3:00");
    }
    function test_flipFromTitleWithCoverBackground_data() {
        return [
            {
                tag: "inline",
                layout: "inline",
                scale: 1
            },
            {
                tag: "inline-scaled",
                layout: "inline",
                scale: .75
            },
            {
                tag: "classic",
                layout: "classic",
                scale: 1
            }
        ];
    }
    function test_flipFromTitleWithCoverBackground(data) {
        failOnWarning(/TypeError|ReferenceError/);
        subject.scale = data.scale;
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: data.layout,
            hoverDetails: "flip",
            artBg: true,
            artBgKeepThumb: false,
            showBg: true,
            progressBarStyle: 10,
            flipInfoButton: false
        });
        player.artUrl = Qt.resolvedUrl("fixtures/cover-white.ppm").toString();
        tryVerify(() => subject.artIsBackground);
        verify(waitForRendering(subject));
        const title = findChild(subject, "titleViewport");
        verify(title !== null && title.visible && title.width > 0);
        const play = findChild(subject, "playArea");
        mouseMove(play);
        wait(450);
        verify(!subject.flipped, "Controls still do not trigger flip");
        mouseMove(title, title.width / 2, title.height / 2);
        wait(200);
        verify(!subject.flipped, "Title hover still has a short delay");
        tryCompare(subject, "flipped", true, 1500);
        mouseMove(testCase, 395, 135);
        tryCompare(subject, "flipped", false, 1000);
    }
    function test_coverPressAndEdgeNeverFlip() {
        subject.configuration = Object.assign({}, defaults, {
            hoverDetails: "flip",
            artClick: "zoom"
        });
        player.artUrl = Qt.resolvedUrl("../package/icon.png").toString();
        const art = findChild(subject, "classicArt");
        tryCompare(art, "coverReady", true);
        mouseMove(art, 1, art.height / 2);
        wait(450);
        verify(!subject.flipped, "The seek ring edge does not trigger flip");
        mousePress(art, art.width / 2, art.height / 2);
        wait(450);
        verify(!subject.flipped, "A held cover click does not trigger flip");
        mouseRelease(art, art.width / 2, art.height / 2);
        verify(subject.zoomOpen, "The configured cover click still works");
        subject.zoomOpen = false;
    }
    function test_flipKeepsSharedBackground_data() {
        return ["color", "glass", "solid", "atmosphere", "cover"].map(style => ({
                    tag: style,
                    style: style
                }));
    }
    function test_flipKeepsSharedBackground(data) {
        subject.configuration = Object.assign({}, defaults, {
            hoverDetails: "flip",
            showBg: true,
            surfaceStyle: data.style === "cover" ? "color" : data.style,
            artBg: data.style === "cover",
            artBgBlur: 0,
            reducedMotion: true
        });
        if (data.style === "cover") {
            player.artUrl = Qt.resolvedUrl("fixtures/cover-white.ppm").toString();
            tryVerify(() => subject.artIsBackground);
        }
        const surface = findChild(subject, "cardSurface");
        compare(surface.parent, subject, "Both faces share the same surface");
        verify(waitForRendering(subject));
        wait(100); // Allow material loaders to finish before comparing the two faces.
        const before = grabImage(subject).pixel(subject.width - 6, subject.height - 6);
        mouseClick(findChild(subject, "flipDetailsButton"));
        verify(subject.flipped);
        verify(waitForRendering(subject));
        const background = findChild(findChild(subject, "flipBack"), "trackInfoBackground");
        verify(background !== null);
        verify(!background.visible, "Details do not paint another background");
        compare(findChild(subject, "cardSurface"), surface);
        compare(grabImage(subject).pixel(subject.width - 6, subject.height - 6), before);
    }
    function test_flipOnlyAfterCoverHover_data() {
        return [
            {
                tag: "normal",
                scale: 1
            },
            {
                tag: "scaled",
                scale: .75
            },
            {
                tag: "loaded-cover",
                scale: 1,
                cover: true
            },
            {
                tag: "loaded-cover-ring",
                scale: .75,
                cover: true,
                ring: true
            }
        ];
    }
    function test_flipOnlyAfterCoverHover(data) {
        subject.scale = data.scale;
        subject.configuration = Object.assign({}, defaults, {
            hoverDetails: "flip",
            showShuffleRepeat: true,
            artClick: "zoom",
            progressBarStyle: data.ring ? 10 : 0
        });
        if (data.cover)
            player.artUrl = Qt.resolvedUrl("../package/icon.png").toString();
        const button = findChild(subject, "flipDetailsButton");
        verify(button.visible, "Info button is available as a backup by default");
        subject.configuration = Object.assign({}, subject.configuration, {
            flipInfoButton: false
        });
        verify(!button.visible);
        const next = findChild(subject, "nextArea");
        mouseMove(findChild(subject, "playArea"));
        wait(450);
        verify(!subject.flipped, "Hovering playback controls never flips");
        mouseClick(findChild(subject, "playArea"));
        compare(player.playCalls, 1);
        const art = findChild(subject, "classicArt");
        if (data.cover)
            tryCompare(art, "coverReady", true);
        mouseMove(art, art.width / 2, art.height / 2);
        wait(200);
        verify(!subject.flipped, "Passing over the cover does not flip immediately");
        mouseMove(findChild(subject, "playArea"));
        wait(450);
        verify(!subject.flipped, "Leaving the cover cancels the pending flip");
        mouseMove(art, art.width / 2, art.height / 2);
        tryCompare(subject, "flipped", true, 1500);
        tryCompare(findChild(subject, "flipBack"), "enabled", true);
        verify(button.visible);
        mouseClick(button);
        verify(!subject.flipped);
        tryCompare(findChild(subject, "playbackFace"), "enabled", true);
        mouseMove(art, art.width / 2, art.height / 2);
        tryCompare(subject, "flipped", true, 1500);
        keyClick(Qt.Key_Escape);
        verify(!subject.flipped);
        subject.configuration = Object.assign({}, subject.configuration, {
            flipInfoButton: true
        });
        mouseClick(button);
        verify(subject.flipped, "Click remains a backup");
        mouseMove(testCase, 395, 135);
        tryCompare(subject, "flipped", false, 1000);
    }
    function test_artTiltKeepsClickTargetsStable() {
        subject.configuration = Object.assign({}, defaults, {
            artTilt: true,
            artClick: "zoom",
            showShuffleRepeat: true
        });
        player.artUrl = Qt.resolvedUrl("../package/icon.png").toString();
        const art = findChild(subject, "classicArt");
        tryCompare(art, "coverReady", true);
        verify(waitForRendering(subject));
        const clickArea = findChild(art, "artClickArea");
        const shuffle = findChild(subject, "shuffleArea");
        const coverPosition = clickArea.mapToItem(subject, 0, 0);
        const buttonPosition = shuffle.mapToItem(subject, 0, 0);
        mouseMove(art, art.width / 2, art.height / 2);
        verify(!art.tilted, "Tilt waits briefly before starting");
        tryCompare(art, "tilted", true);
        wait(220);
        const face = findChild(art, "artFace");
        const topLeft = face.mapToItem(art, 0, 0), topRight = face.mapToItem(art, face.width, 0);
        const bottomLeft = face.mapToItem(art, 0, face.height), bottomRight = face.mapToItem(art, face.width, face.height);
        verify(Math.abs((topRight.x - topLeft.x) - (bottomRight.x - bottomLeft.x)) > 0.1, "Perspective makes the near and far edges different widths");
        compare(clickArea.mapToItem(subject, 0, 0), coverPosition);
        compare(shuffle.mapToItem(subject, 0, 0), buttonPosition);
        mouseClick(clickArea);
        verify(subject.zoomOpen, "The cover remains clickable during tilt");
        subject.zoomOpen = false;
        mouseClick(shuffle);
        compare(player.shuffle, true);
        tryCompare(art, "tilted", false);
        subject.configuration = Object.assign({}, subject.configuration, {
            reducedMotion: true
        });
        mouseMove(art, art.width / 2, art.height / 2);
        wait(200);
        verify(!art.tilted, "Reduced motion disables decorative tilt");
    }
    function test_marqueeScrollsOnDisplayClock() {
        player.track = "A very long track title that surely needs scrolling";
        subject.configuration = Object.assign({}, defaults, {
            marquee: true
        });
        const texts = findChild(subject, "layoutTexts");
        verify(texts.marquee);
        tryVerify(() => texts.marqueeOffset > 0, 4000);
        subject.configuration = Object.assign({}, defaults, {
            marquee: true,
            reducedMotion: true
        });
        compare(texts.marqueeOffset, 0);
    }
    function test_lyricsOnlyLayout() {
        testCase.width = 420;
        testCase.height = 360;
        subject.samplePlayback = true;
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: "lyrics",
            showLyrics: false,
            scrollVolume: true
        });
        subject.width = 380;
        subject.height = 320;
        compare(subject.implicitWidth, 380);
        compare(subject.implicitHeight, 320);
        verify(waitForRendering(subject));
        const document = findChild(subject, "lyricsDocument");
        verify(document !== null);
        compare(document.count, 6);
        compare(document.currentIndex, 2);
        tryVerify(() => document.currentItem !== null);
        const current = document.currentItem;
        tryVerify(() => current.y >= document.contentY && current.y + current.height <= document.contentY + document.height);
        verify(subject.lyricLine.length > 0);
        compare(findChild(subject, "playArea"), null);
        compare(findChild(subject, "canvasLoader"), null);
        compare(findChild(subject, "classicArt"), null);
        compare(findChild(subject, "volumeWheel").enabled, false);
    }

    function test_hiddenViewStopsLyricsClock() {
        subject.configuration = Object.assign({}, defaults, {
            showLyrics: true
        });
        subject.isPlaying = true;
        const clock = findChild(subject, "lyricsClock");
        verify(clock !== null);
        clock.parent.lines = [
            {
                time: 0,
                text: "A verse"
            }
        ];
        verify(clock.ticking);
        subject.visible = false;
        verify(!clock.ticking);
        subject.visible = true;
        verify(clock.ticking);
    }

    function test_lyricsParsing() {
        const lyrics = createTemporaryObject(lyricsComponent, testCase);
        const lines = lyrics.parse("[00:01.00]first\n[00:03.50][00:05]again\nno tag");
        compare(lines.map(line => line.time), [1, 3.5, 5]);
        compare(lines.map(line => line.text), ["first", "again", "again"]);
        compare(lyrics.requestKey, "", "No request without track metadata");
    }
    function test_idleMessageAndAmbientWave() {
        subject.player = null;
        subject.configuration = Object.assign({}, defaults, {
            alwaysVisible: true,
            idleText: true,
            idleAmbient: true
        });
        backend.hasAudio = false;
        compare(findChild(subject, "titleViewport").children[0].text, "Nothing playing");
        const wave = findChild(subject, "canvasLoader").parent;
        verify(wave.ambient && wave.hasAudio, "The ambient wave draws without audio");
        backend.hasAudio = true;
    }
    function test_pausedDimAndFade() {
        subject.isPlaying = false;
        subject.configuration = Object.assign({}, defaults, {
            dimWhenPaused: true,
            fadeVizWhenPaused: true
        });
        tryCompare(findChild(subject, "layoutLoader"), "opacity", 0.55);
        tryCompare(findChild(subject, "canvasLoader").parent, "opacity", 0.28);
        subject.isPlaying = true;
        tryCompare(findChild(subject, "layoutLoader"), "opacity", 1);
    }
    function test_batterySaverDropsGlow() {
        subject.configuration = Object.assign({}, defaults, {
            batterySaver: true,
            glowWave: true
        });
        const wave = findChild(subject, "canvasLoader").parent;
        verify(wave.glowWave);
        subject.onBattery = true;
        verify(!wave.glowWave, "No glow on battery");
    }
    function test_scrollChangesSystemVolume() {
        subject.systemVolumeCommandSourceComponent = volumeCommandComponent;
        subject.configuration = Object.assign({}, defaults, {
            scrollVolume: true
        });
        // Stay in the card margin: font scaling can move the seek bar over
        // the old fixed point in the middle of the layout.
        mouseWheel(subject, subject.width - 5, 5, 0, 120);
        compare(volumeCommands.length, 1);
        verify(volumeCommands[0].includes("system_volume.sh"));
        verify(volumeCommands[0].includes(" 0.0400 "));
        compare(player.volume, 0.5, "Wheel scrolling must leave MPRIS volume alone");
        const worker = findChild(subject, "volumeWorker");
        worker.item.newData(volumeCommands[0], {
            stdout: "0.54"
        });
        fuzzyCompare(subject.displayedVolume, 0.54, 0.000001);
        verify(findChild(subject, "volumeOsd").shown);
    }
    function test_scrollVolumeOnPanelPill() {
        subject.systemVolumeCommandSourceComponent = volumeCommandComponent;
        subject.presentation = "pill";
        subject.width = 300;
        subject.height = 30;
        subject.configuration = Object.assign({}, defaults, {
            scrollVolume: true,
            pillControls: "all"
        });
        mouseWheel(subject, 150, 15, 0, 120);
        compare(volumeCommands.length, 1, "Wheel over the pill text must reach system volume");
    }

    function test_volumeHighResolutionAndQueue() {
        subject.systemVolumeCommandSourceComponent = volumeCommandComponent;
        subject.configuration = Object.assign({}, defaults, {
            scrollVolume: true
        });
        verify(!subject.scrollSystemVolume(0, 0));
        verify(subject.scrollSystemVolume(0, 10));
        compare(volumeCommands.length, 1);
        verify(volumeCommands[0].includes(" 0.0100 "));
        mouseWheel(subject, subject.width - 5, 5, 120, 0);
        compare(volumeCommands.length, 1, "Horizontal scroll must not change volume");
        mouseWheel(subject, subject.width - 5, 5, 0, -120);
        compare(volumeCommands.length, 1, "Steps wait for the active command");
        const worker = findChild(subject, "volumeWorker");
        worker.item.newData(volumeCommands[0], {
            stdout: "0.51"
        });
        compare(volumeCommands.length, 2);
        verify(volumeCommands[1].includes(" -0.0400 "));
        worker.item.newData(volumeCommands[1], {
            stdout: "0.47"
        });
        fuzzyCompare(subject.displayedVolume, 0.47, 0.000001);
        const osd = findChild(subject, "volumeOsd");
        verify(osd.x >= 0 && osd.x + osd.width <= subject.width);
        subject.configuration = Object.assign({}, defaults, {
            scrollVolume: false
        });
        verify(!subject.scrollSystemVolume(120, 0));
        verify(!osd.shown);
    }

    function test_cardRingSeekWithPlasmaUnits() {
        subject.positionUnitsPerSecond = 1000000;
        player.length = 180000000;
        player.position = 60000000;
        subject.configuration = Object.assign({}, defaults, {
            progressBarStyle: 10
        });
        const area = findChild(subject, "ringSeekArea");
        verify(area && area.visible);
        mouseClick(area, area.width - 4, area.height / 2);
        fuzzyCompare(player.position, 45000000, 1000);
    }

    function test_panelSeekRecoversAfterMissingDuration() {
        subject.presentation = "pill";
        subject.configuration = Object.assign({}, defaults, {
            pillProgress: "bar",
            progressBarStyle: 0,
            seekGestures: false
        });
        const progress = findChild(subject, "pillStyledProgress");
        const area = findChild(progress, "pbArea");
        waitForRendering(subject);
        verify(progress.visible);
        mouseClick(area, area.width / 2, area.height / 2);
        fuzzyCompare(player.position, 90, 0.1);
        player.length = 0;
        player.track = "Short without duration";
        verify(!progress.visible);
        player.length = 120;
        player.track = "Next video";
        tryCompare(progress, "visible", true);
        mouseClick(area, area.width / 2, area.height / 2);
        fuzzyCompare(player.position, 60, 0.1);
    }

    function test_panelStyledProgressAndWindowEffects() {
        subject.presentation = "pill";
        subject.surfaceEffectMargin = 12;
        subject.configuration = Object.assign({}, defaults, {
            pillProgress: "bar",
            progressBarStyle: 4,
            showBg: true,
            cardShadow: "lifted"
        });
        const progress = findChild(subject, "pillStyledProgress");
        verify(progress.visible);
        compare(progress.style, 4);
        verify(!progress.showTimes);
        const wave = findChild(progress, "waveformSeek");
        compare(wave.height, 8);
        verify(wave.y + wave.height <= progress.height);
        const surface = findChild(subject, "cardSurface");
        compare(surface.shadowMargin, 12);
        tryVerify(() => !!findChild(subject, "cardShadow"));
        for (const layer of findChild(subject, "cardShadow").layers)
            verify(layer.y + layer.blur * 1.5 <= 12, "Shadow must fade inside the popup padding");
        subject.configuration = Object.assign({}, subject.configuration, {
            artBgTransparency: 0
        });
        compare(findChild(subject, "cardShadow").parent.opacity, 0);
        subject.surfaceEffectMargin = 160;
    }

    function test_panelPill() {
        subject.presentation = "pill";
        subject.configuration = Object.assign({}, defaults, {
            pillControls: "all",
            pillProgress: "underline",
            pillContent: "artist-title"
        });
        waitForRendering(subject);
        compare(subject.implicitHeight, 30);
        verify(subject.implicitWidth > 60 && subject.implicitWidth <= 300, "The pill follows its content up to the maximum width");
        compare(findChild(subject, "pillPrimary").text, "Artist");
        compare(findChild(subject, "pillSecondary").text, "Track");
        verify(findChild(subject, "pillUnderline").visible);
        mouseClick(findChild(subject, "pillPlayArea"));
        compare(player.playCalls, 1);
        mouseClick(findChild(subject, "pillPrevArea"));
        compare(player.previousCalls, 1);
        mouseClick(findChild(subject, "pillNextArea"));
        compare(player.nextCalls, 1);
        subject.configuration = Object.assign({}, subject.configuration, {
            pillControls: "play"
        });
        verify(!findChild(subject, "pillPrevArea").visible);
        verify(findChild(subject, "pillPlayArea").visible);
        verify(!findChild(subject, "pillNextArea").visible);
        subject.configuration = Object.assign({}, subject.configuration, {
            pillControls: "none"
        });
        verify(!findChild(subject, "pillPlayArea").visible);
        let popups = 0;
        subject.popupRequested.connect(() => popups++);
        mouseClick(findChild(subject, "pillClickArea"), 8, 15);
        compare(popups, 1, "A click on the pill asks the host for the full card");
        subject.configuration = Object.assign({}, defaults, {
            pillClick: "toggle"
        });
        mouseClick(findChild(subject, "pillClickArea"), 8, 15);
        compare(player.playCalls, 2, "pillClick toggle plays/pauses");
        compare(popups, 1);
    }
    function test_panelPillHoverControls() {
        subject.presentation = "pill";
        subject.configuration = Object.assign({}, defaults, {
            pillControls: "all",
            pillControlsOnHover: true
        });
        waitForRendering(subject);
        mouseMove(testCase, testCase.width - 1, testCase.height - 1);
        const controls = findChild(subject, "pillControls");
        tryCompare(controls, "opacity", 0);
        verify(!controls.enabled);
        const pillWidth = subject.implicitWidth;
        mouseMove(subject, 10, 15);
        tryCompare(controls, "opacity", 1);
        verify(controls.enabled);
        compare(subject.implicitWidth, pillWidth);
        mouseClick(findChild(subject, "pillPrevArea"));
        mouseClick(findChild(subject, "pillPlayArea"));
        mouseClick(findChild(subject, "pillNextArea"));
        compare(player.previousCalls, 1);
        compare(player.playCalls, 1);
        compare(player.nextCalls, 1);
        mouseMove(testCase, testCase.width - 1, testCase.height - 1);
        tryCompare(controls, "opacity", 0);
        verify(!controls.enabled);
        compare(subject.implicitWidth, pillWidth);
        subject.configuration = Object.assign({}, subject.configuration, {
            pillControlsOnHover: false
        });
        compare(controls.opacity, 1);
        verify(controls.enabled);
    }
    function test_panelPillLongMetadataStaysInside() {
        subject.presentation = "pill";
        subject.configuration = Object.assign({}, defaults, {
            pillMaxWidth: 300,
            pillContent: "title-artist"
        });
        player.track = "HEROES X LEVELS | Tik tok versión | Remix - DjLD and a longer title";
        player.artist = "";
        subject.width = 300;
        waitForRendering(subject);

        const primary = findChild(subject, "pillPrimary");
        verify(primary.truncated, "Long track titles should be elided");
        verify(primary.mapToItem(subject, primary.width, 0).x <= subject.width - 10, "Track title must stay inside the pill's right padding");

        player.artist = "An artist with a very long name";
        waitForRendering(subject);
        const secondary = findChild(subject, "pillSecondary");
        verify(primary.mapToItem(subject, primary.width, 0).x <= subject.width - 10, "Primary text must stay inside the pill with an artist");
        verify(secondary.mapToItem(subject, secondary.width, 0).x <= subject.width - 10, "Secondary text must stay inside the pill");
    }
    function test_classicLongMetadataStaysInside() {
        subject.presentation = "card";
        subject.width = 220;
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: "classic",
            marquee: false
        });
        player.track = "A very long live track title with several featured artists and a remix name";
        player.artist = "A long artist name with a featured guest";
        waitForRendering(subject);
        const texts = findChild(subject, "layoutTexts");
        const title = findChild(subject, "titleViewport");
        const artist = findChild(subject, "artistLine");
        verify(texts !== null && title !== null && artist !== null);
        verify(texts.mapToItem(subject, texts.width, 0).x <= subject.width, "The text column stays within the card");
        verify(title.width <= texts.width && title.clip, "The title stays clipped to its text column");
        verify(artist.width <= texts.width, "The artist is elided within the text column");
        subject.width = 360;
    }
    function test_panelIcon() {
        subject.presentation = "pillicon";
        subject.configuration = Object.assign({}, defaults, {
            pillEq: "live"
        });
        compare(subject.implicitWidth, 30);
        compare(subject.implicitHeight, 30);
        verify(findChild(subject, "pillIconArt").visible);
        subject.configuration = Object.assign({}, defaults, {
            pillEq: "wave"
        });
        verify(findChild(subject, "pillOrbit").visible, "The mini orbit ring surrounds the cover");
        subject.configuration = Object.assign({}, defaults, {
            pillEq: "visualizer",
            showArtThumb: false
        });
        verify(!findChild(subject, "pillIconArt").visible, "Show artwork off leaves only the visualizer");
        verify(findChild(subject, "pillIconWave").visible);
        subject.configuration = Object.assign({}, defaults, {
            pillEq: "live",
            showArtThumb: false
        });
        verify(findChild(subject, "pillIconArt").visible, "The icon never goes blank without a visualizer");
    }
    function test_defaultCardLoadsNoMaterialLayers() {
        subject.configuration = Object.assign({}, defaults, {
            showBg: true
        });
        compare(findChild(subject, "cardMaterial"), null);
        compare(findChild(subject, "cardShadow"), null);
        compare(findChild(subject, "cardGrain"), null);
        compare(findChild(subject, "bassGlow"), null);
    }
    function test_cardMaterials_data() {
        return ["glass", "liquid", "solid", "atmosphere"].map(material => ({
                    tag: material,
                    material: material
                }));
    }
    function test_cardMaterials(data) {
        subject.configuration = Object.assign({}, defaults, {
            showBg: true,
            surfaceStyle: data.material,
            glassTint: "cover",
            cardShadow: "lifted",
            edgeHighlight: true,
            grain: true,
            bassPulse: true
        });
        tryVerify(() => findChild(subject, "cardMaterial") !== null);
        verify(findChild(subject, "cardShadow") !== null);
        verify(findChild(subject, "cardGrain") !== null);
        verify(findChild(subject, "bassGlow") !== null);
        waitForRendering(subject);
        compare(Qt.colorEqual(subject.textColor, "#1e241d"), data.material === "solid", "Solid cards use dark ink");
        compare(Qt.colorEqual(subject.controlColor, "#1e241d"), data.material === "solid");
    }
    function test_glassTintVariants() {
        for (const material of ["glass", "liquid"]) {
            for (const tint of ["clear", "frost", "smoke", "cover", "custom"]) {
                subject.configuration = Object.assign({}, defaults, {
                    showBg: true,
                    surfaceStyle: material,
                    glassTint: tint,
                    glassTintColor: "#123456"
                });
                const layer = findChild(subject, "cardMaterial");
                verify(layer !== null);
                compare(layer.glassTint, tint);
                compare(layer.glassTintColor.toString(), "#123456");
                verify(waitForRendering(layer));
            }
        }
    }
    function test_solidColourSetsCardAndInk() {
        subject.configuration = Object.assign({}, defaults, {
            showBg: true,
            surfaceStyle: "solid"
        });
        const layer = findChild(subject, "cardMaterial");
        compare(layer.solidColor.toString(), defaults.solidColor);
        verify(subject.lightCard);
        // A dark solid card keeps the light system text and icons.
        subject.configuration = Object.assign({}, subject.configuration, {
            solidColor: "#2a2e33"
        });
        compare(layer.solidColor.toString(), "#2a2e33");
        verify(!subject.lightCard);
        verify(!Qt.colorEqual(subject.textColor, "#1e241d"));
        verify(waitForRendering(layer));
    }
    function test_posterClockReplacesTimeLabels() {
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: "poster",
            posterLines: 2
        });
        compare(subject.implicitHeight, 144);
        compare(findChild(subject, "posterClock").text, "1:00");
        verify(!findChild(subject, "totalTimeLabel").visible, "The large clock replaces the bar's labels");
        compare(findChild(subject, "posterMeta").text, "ARTIST");
        subject.configuration = Object.assign({}, defaults, {
            layoutMode: "poster",
            posterClock: false
        });
        verify(!findChild(subject, "posterClock").visible);
        verify(findChild(subject, "totalTimeLabel").visible);
    }

    function test_playerChangesClearOldArtwork() {
        player.artUrl = Qt.resolvedUrl("../package/icon.png").toString();
        compare(subject.artUrl, player.artUrl);
        subject.player = null;
        compare(subject.artUrl, "");
        verify(!subject.shouldShow);
        subject.configuration = Object.assign({}, defaults, {
            alwaysVisible: true
        });
        verify(subject.shouldShow);
    }

    function test_coverPaletteAndStyleReachTheVisibleWave() {
        subject.configuration = Object.assign({}, defaults, {
            visualizerType: 15,
            vizColorMode: "cover",
            accentFromArt: true,
            simpleRender: true,
            ribbonCurvature: 0.75,
            bloom: 1.25
        });
        subject.coverPalette = {
            dominant: Qt.rgba(1, 0, 0, 1),
            dominantContrast: Qt.rgba(0, 0, 1, 1),
            highlight: Qt.rgba(0, 1, 0, 1)
        };
        const loader = findChild(subject, "canvasLoader");
        tryVerify(() => loader.item !== null);
        compare(loader.item.visualizerType, 15);
        compare(loader.item.ribbonCurvature, 0.75);
        compare(loader.item.bloom, 1.25);
        verify(Qt.colorEqual(loader.item.waveColor, "lime"));
        verify(Qt.colorEqual(loader.item.coverColor1, "red"));
        verify(Qt.colorEqual(loader.item.coverColor2, "blue"));
        subject.configuration = Object.assign({}, subject.configuration, {
            accentFromArt: false
        });
        verify(Qt.colorEqual(loader.item.waveColor, "lime"), "Cover mode uses the album accent independently of accentFromArt");
        subject.coverPalette = null;
        player.artUrl = Qt.resolvedUrl("fixtures/cover-red-blue.ppm").toString();
        tryVerify(() => subject.coverColor1.r > subject.coverColor1.g + 0.4);
        tryVerify(() => subject.coverColor2.b > subject.coverColor2.r + 0.3);
        subject.player = null;
        verify(Qt.colorEqual(loader.item.waveColor, subject.baseWaveColor), "No stale cover accent after player removal");
    }
    function test_ambientDesktopGlowSoundReactivity() {
        subject.isPlaying = true;
        subject.configuration = Object.assign({}, defaults, {
            showBg: true,
            ambientGlow: true,
            ambientGlowRadius: 75,
            ambientGlowIntensity: 0.8,
            ambientGlowMode: "cover"
        });
        const ambientGlow = findChild(subject, "ambientDesktopGlow");
        verify(ambientGlow !== null, "Ambient desktop glow item must exist when enabled");
        verify(ambientGlow.radialBleed, "Ambient desktop glow must use multi-stop radial bleed");
        compare(ambientGlow.margin, 75);
        compare(ambientGlow.bleedStops.length, 4, "Must have 4 stops for multi-stop bleed falloff");

        // Verify sound reactivity: loader opacity increases with bass energy
        const loader = findChild(subject, "ambientGlowLoader");
        verify(loader !== null, "ambientGlowLoader must exist");
        tryCompare(loader, "opacity", 0.48);
        const calmOpacity = loader.opacity;

        // Surge bass kick
        backend.bass = 0.95;
        tryVerify(() => loader.opacity > calmOpacity + 0.1, 500, "Ambient glow opacity must increase on bass kick");

        // When ambientGlow is false, glow item must not exist
        subject.configuration = Object.assign({}, subject.configuration, {
            ambientGlow: false
        });
        compare(loader.active, false, "Loader must become inactive when ambientGlow is false");
        tryVerify(() => !findChild(subject, "ambientDesktopGlow"), 500, "Ambient glow item must be destroyed when disabled");
    }
}
