pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as Controls
import "layouts" as Layouts
import "../code/Layouts.js" as LayoutSizes
import "../code/AudioFormat.js" as AudioFormat
import "../code/ColourStyle.js" as ColourStyle
import "../code/MediaSource.js" as MediaSource
import "text"
import "debug"

Item {
    id: root

    required property var configuration
    required property var visualizer
    // Plasma's configuration is observable; JS-object hosts supply their save path.
    property var setLyricsOffset: function (value) {
        configuration.lyricsOffset = value;
    }
    property var player: null
    property bool isPlaying: false
    // Synthetic previews must not send sample metadata to lyrics services.
    property bool samplePlayback: false
    property Item backdropSource: null
    // Hosts with a separate window can constrain shadows to its padding.
    property real surfaceEffectMargin: 160
    // Host scale is separate from logical layout size, for artwork sampling.
    property real renderScale: scale
    property color accentColor: "#b4befe"
    property color systemTextColor: "#cdd6f4"
    property string defaultFontFamily: Qt.application.font.family
    property Component fallbackIcon
    property Component systemVolumeCommandSourceComponent: visualizer?.commandSourceComponent ?? null
    // Optional host override; otherwise all hosts share the album extractor.
    property var coverPalette: null
    // "card" follows layoutMode; hosts use "pill" or "pillicon" in panels.
    property string presentation: "card"
    // Pill click with pillClick "popup": the host opens the full card.
    signal popupRequested
    readonly property color baseWaveColor: configuration.useSystemAccent ? accentColor : configuration.customColor
    readonly property color coverColor1: coverPalette ? coverPalette.dominant : (coverSampler.item?.primary ?? baseWaveColor)
    readonly property color coverColor2: coverPalette ? coverPalette.dominantContrast : (coverSampler.item?.secondary ?? baseWaveColor)
    readonly property color coverAccent: coverPalette ? coverPalette.highlight : (coverSampler.item?.accent ?? baseWaveColor)
    Loader {
        id: coverSampler
        active: !root.coverPalette && root.shouldShow && root.artUrl !== "" && (root.configuration.accentFromArt || root.configuration.vizColorMode === "cover" || (root.configuration.showBg && (root.configuration.surfaceStyle === "atmosphere" || (["glass", "liquid"].includes(root.configuration.surfaceStyle) && root.configuration.glassTint === "cover"))))
        sourceComponent: CoverColors {
            source: root.artUrl
            fallback: root.baseWaveColor
        }
    }
    // Zero preserves Plasma's historical unit detection; Quickshell uses seconds.
    property real positionUnitsPerSecond: 0
    // Decorative motion shares audio frames; it must not start its own
    // display-refresh animation loop on every monitor.
    readonly property real visualFrameTime: visualizer.frameTimeMs ?? 0

    // Hosts that also size or hide their window pass their own answer.
    property bool shouldShow: playbackVisibility.shown
    // Keeps a paused widget on screen, for example while its popup is open.
    property bool keepShown: false
    PlaybackVisibility {
        id: playbackVisibility
        configuration: root.configuration
        hasPlayer: root.hasPlayer
        isPlaying: root.isPlaying
        held: root.cardHovered || root.keepShown
    }
    implicitWidth: (layoutLoader.item as Item)?.implicitWidth ?? 360
    implicitHeight: (layoutLoader.item as Item)?.implicitHeight ?? 104
    readonly property bool hasPlayer: !!player
    property string artist: player?.artist ?? ""
    property string track: player?.track ?? ""
    property string playerArtUrl: player?.artUrl ?? ""
    readonly property string desktopEntry: player?.desktopEntry ?? ""

    // Track information (Plasma PlayerContainer or Quickshell MprisPlayer).
    readonly property string album: player?.album ?? player?.trackAlbum ?? ""
    readonly property var playerSelector: ({
            service: player?.dbusName ?? "",
            pid: player?.instancePid ?? 0,
            identity: playerName
        })
    readonly property var metadata: player?.metadata ?? metadataBridge.result.metadata ?? ({})
    readonly property var formatBadges: AudioFormat.badges(metadata)
    MediaLookup {
        id: metadataBridge
        mode: "metadata"
        active: root.hasPlayer && root.visible && !root.samplePlayback && root.player?.metadata === undefined
        payload: Object.assign({}, root.playerSelector, {
            track: root.track,
            artist: root.artist,
            album: root.album
        })
        commandSourceComponent: root.visualizer.commandSourceComponent ?? null
    }
    readonly property string genre: {
        const value = metadata["xesam:genre"];
        return Array.isArray(value) ? value.join(", ") : String(value ?? "");
    }
    readonly property int trackNumber: Number(metadata["xesam:trackNumber"] ?? 0) || 0
    readonly property string year: String(metadata["xesam:contentCreated"] ?? "").slice(0, 4)
    readonly property string playerName: player?.identity ?? ""
    readonly property string sourceName: MediaSource.displayName(playerName, desktopEntry, player?.dbusName ?? "", metadata)
    readonly property string sourceHost: MediaSource.siteHost(playerName, desktopEntry, player?.dbusName ?? "", metadata)
    readonly property string faviconUrl: faviconLookup.status === "ready" ? faviconLookup.result.url ?? "" : sourceHost !== "" ? "https://" + sourceHost + "/favicon.ico" : ""
    MediaLookup {
        id: faviconLookup
        mode: "favicon"
        active: root.hasPlayer && root.visible && !root.samplePlayback && (root.configuration.showSource || root.configuration.showPlayerSwitch) && root.sourceHost !== ""
        payload: ({
                host: root.sourceHost
            })
        commandSourceComponent: root.visualizer.commandSourceComponent ?? null
    }
    readonly property real volume: player && player.volume !== undefined ? player.volume : -1
    readonly property string lengthText: {
        const length = player ? (player.length || player.mprisLength || 0) : 0;
        if (length <= 0)
            return "";
        const units = positionUnitsPerSecond > 0 ? positionUnitsPerSecond : length >= 1000000 ? 1000000 : length >= 10000 ? 1000 : 1;
        const seconds = Math.floor(length / units);
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
    }
    // Hosts that know every running player set these for the player switcher.
    property int playerCount: hasPlayer ? 1 : 0
    property var switchPlayer: null
    readonly property bool visualizerOnly: layoutMode === "visualizer"
    onVisualizerOnlyChanged: {
        if (visualizerOnly)
            zoomOpen = false;
    }
    readonly property bool lyricsEnabled: !visualizerOnly && ((configuration.showLyrics ?? false) || layoutMode === "lyrics")
    readonly property var lyricLines: samplePlayback && lyricsEnabled ? [
        {
            time: 0,
            text: I18n.i18n("The light falls softly on the water")
        },
        {
            time: 8,
            text: I18n.i18n("And the city fades to blue")
        },
        {
            time: 16,
            text: I18n.i18n("Let the evening drift away")
        },
        {
            time: 24,
            text: I18n.i18n("There is nothing left to hurry")
        },
        {
            time: 32,
            text: I18n.i18n("Just a little room to stay")
        },
        {
            time: 40,
            text: I18n.i18n("With the rhythm of the rain")
        }
    ] : lyricsLoader.item?.lines ?? []
    readonly property real lyricPosition: lyricsLoader.item?.positionSeconds ?? 0
    readonly property int lyricIndex: samplePlayback && lyricsEnabled ? 2 : lyricsLoader.item?.currentIndex ?? -1
    readonly property string lyricLine: lyricIndex >= 0 && lyricIndex < lyricLines.length ? lyricLines[lyricIndex].text : ""
    readonly property string lyricNotice: samplePlayback ? "" : lyricsLoader.item?.localWarning ?? ""
    readonly property string lyricDisplayLine: lyricLine || lyricNotice
    readonly property string lyricStatus: !hasPlayer ? "idle" : (trackUnknown || artist === "") && !metadata["xesam:url"] ? "metadata" : samplePlayback ? "ready" : lyricsLoader.item?.status ?? "loading"

    readonly property string detailsMode: visualizerOnly || layoutMode === "lyrics" || !hasPlayer || trackUnknown ? "off" : (configuration.hoverDetails ?? "off")
    readonly property bool panelForm: layoutMode === "pill" || layoutMode === "pillicon"
    readonly property bool flipEnabled: detailsMode === "flip" && layoutMode !== "strip" && !panelForm
    property var flipHoverTargets: []
    function registerFlipHoverTarget(target, inset = 0) {
        if (!flipHoverTargets.some(entry => entry.item === target))
            flipHoverTargets = flipHoverTargets.concat([
                {
                    item: target,
                    inset: inset
                }
            ]);
    }
    function unregisterFlipHoverTarget(target) {
        flipHoverTargets = flipHoverTargets.filter(entry => entry.item !== target);
    }
    readonly property bool flipTargetHovered: {
        if (!shouldShow || !flipEnabled || flipped || !front.enabled || zoomOpen || !cardHovered || flipPress.pressed)
            return false;
        for (const entry of flipHoverTargets) {
            const target = entry.item;
            if (!target || !target.visible || target.width <= 0 || target.height <= 0)
                continue;
            const point = target.mapFromItem(root, detailsPointer.x, detailsPointer.y);
            const inset = Math.min(entry.inset, target.width / 4, target.height / 4);
            if (point.x >= inset && point.x <= target.width - inset && point.y >= inset && point.y <= target.height - inset)
                return true;
        }
        return false;
    }
    onFlipTargetHoveredChanged: {
        if (flipTargetHovered)
            flipDelay.restart();
        else
            flipDelay.stop();
    }
    TapHandler {
        id: flipPress
        target: null
        enabled: root.shouldShow && root.flipEnabled
        // Right-click belongs to the host's applet/settings menu.
        acceptedButtons: Qt.LeftButton
        gesturePolicy: TapHandler.DragThreshold
    }
    Timer {
        id: flipDelay
        interval: 350
        onTriggered: {
            if (root.flipTargetHovered) {
                root.detailsOpen = true;
                root.forceActiveFocus();
            }
        }
    }
    property bool detailsOpen: false
    property bool detailsHovered: false
    property bool detailsHoverHeld: false
    readonly property point detailsPointer: cardHover.point.position
    activeFocusOnTab: flipEnabled
    Keys.onEscapePressed: detailsOpen = false
    Keys.onReturnPressed: if (flipEnabled)
        detailsOpen = !detailsOpen
    onCardHoveredChanged: {
        if (cardHovered) {
            detailsLeave.stop();
            flipLeave.stop();
            detailsHoverHeld = true;
        } else {
            detailsLeave.restart();
            if (flipped)
                flipLeave.restart();
        }
    }
    onDetailsHoveredChanged: {
        if (detailsHovered)
            detailsLeave.stop();
        else if (!cardHovered)
            detailsLeave.restart();
    }
    Timer {
        id: detailsLeave
        interval: 250
        onTriggered: if (!root.cardHovered && !root.detailsHovered)
            root.detailsHoverHeld = false
    }
    Timer {
        id: flipLeave
        interval: 300
        onTriggered: if (!root.cardHovered)
            root.detailsOpen = false
    }
    readonly property bool flipped: flipEnabled && detailsOpen
    onFlipEnabledChanged: {
        if (!flipEnabled)
            detailsOpen = false;
    }
    // Tooltip and drawer are shown by the host in a popup outside the card.
    readonly property bool detailsVisible: shouldShow && (detailsMode === "tooltip" || detailsMode === "drawer" || (detailsMode === "flip" && (layoutMode === "strip" || panelForm))) && (cardHovered || detailsHovered || detailsHoverHeld)
    readonly property string detailsPopupMode: detailsMode === "drawer" ? "drawer" : "tooltip"
    // Solid cards are light: system text and controls switch to dark ink.
    readonly property var appearance: ColourStyle.appearance(configuration, accentColor, systemTextColor, coverAccent, artUrl !== "")
    readonly property bool lightCard: appearance.light
    readonly property color textColor: appearance.text
    // Text edge for busy wallpapers. Shadow: TextEdge draws a soft shadow
    // behind untouched glyphs. Outline: Qt's native halo (offset copies drawn
    // behind each glyph, crisp, and fading with the text) at partial
    // strength, plus TextEdge's ambient glow. Frosted: LayoutTexts sets the
    // track text on a TextPanel; smaller labels elsewhere take the shadow.
    // The software renderer has no effects, so it keeps Qt's Outline/Raised
    // a little stronger.
    readonly property bool softTextEdge: !GpuDebug.noLayers && GraphicsInfo.api !== GraphicsInfo.Software
    function edgeStyle(mode) {
        return mode === "outline" ? Text.Outline : (mode === "shadow" || mode === "frosted") && !softTextEdge ? Text.Raised : Text.Normal;
    }
    function edgeInk(edgeColor) {
        return Qt.rgba(edgeColor.r, edgeColor.g, edgeColor.b, (softTextEdge ? 0.35 : 0.6) * edgeColor.a);
    }
    readonly property bool textPanel: configuration.textStyle === "frosted"
    readonly property int textStyle: edgeStyle(configuration.textStyle)
    readonly property color textEdgeColor: ColourStyle.edge(configuration.textStyleAutoColor ?? true, configuration.textStyleColor ?? "#101318", textColor)
    readonly property color textStyleColor: edgeInk(textEdgeColor)
    readonly property color lyricsEdgeColor: ColourStyle.edge(configuration.lyricsTextStyleAutoColor ?? true, configuration.lyricsTextStyleColor ?? "#101318", textColor)
    // The TextEdge mode with GPU effects: "outline" or "shadow", else "none".
    readonly property string textEdge: !softTextEdge ? "none" : textPanel ? "shadow" : configuration.textStyle === "outline" || configuration.textStyle === "shadow" ? configuration.textStyle : "none"
    readonly property color waveColor: appearance.wave
    readonly property color baseControlColor: appearance.control
    readonly property var linkedColors: ColourStyle.linked(configuration, waveColor, baseControlColor, accentColor, coverColor1, coverColor2, visualizer.high ?? 0, visualFrameTime / 1000)
    readonly property color controlColor: linkedColors.control
    readonly property color controlsAccent: linkedColors.controlAccent
    readonly property color progressWaveColor: linkedColors.progressWave
    readonly property var progressColors: linkedColors.progressStops
    readonly property color pgStartColor: linkedColors.start
    readonly property color pgEndColor: linkedColors.end

    // Well-behaved sources (Spotify, a normal youtube.com tab, tagged local
    // files) publish xesam:title and never reach any of this. What follows is
    // only for the ones that publish nothing: a browser tab pointed straight at a
    // CDN link, mpv on a `yt-dlp -g` URL, a proxy that strips the page. Plasma
    // then falls back to the URL cut at its last slash, and since googlevideo
    // links carry an unencoded "mime=video/mp4" that reaches us as a 300-char
    // query fragment ("mp4&rqh=1&gir=yes&clen=…").
    readonly property string displayTrack: _prettifyTrack(track)
    readonly property bool trackUnknown: hasPlayer && displayTrack === ""
    readonly property string sourceHint: trackUnknown ? _sourceHint(track) : ""

    // A name worth putting on the card, or "" when there is none. Never invents
    // a title — an unusable value becomes the "no metadata" state instead.
    function _prettifyTrack(raw) {
        const s = (raw || "").trim();
        if (s === "")
            return "";

        const urlParts = s.match(/^[a-z][a-z0-9+.-]*:\/\/([^/?#]*)([^?#]*)/i);
        const isPath = !urlParts && s.startsWith("/");
        // Leftover key=value&key=value soup. Real titles don't look like this.
        const isDebris = s.indexOf("&") !== -1 && (s.match(/[a-z0-9_]+=[^&]*/gi) || []).length >= 3;
        if (!urlParts && !isPath && !isDebris)
            return s;
        if (isDebris && !urlParts)
            return "";

        let name = urlParts ? urlParts[2] : s.split("?")[0];
        try {
            name = decodeURIComponent(name);
        } catch (e)
        // malformed %-escape: keep the raw form
        {}
        name = (name.split("/").filter(part => part !== "").pop() || "").replace(/\.[a-z0-9]{1,5}$/i, "").replace(/[_+]+/g, " ").trim();
        // A filename carries information; a generic stream endpoint does not.
        return /^(videoplayback|playback|stream|index|master|manifest|playlist)$/i.test(name) ? "" : name;
    }

    // Shown under "No track metadata" so the card still says where the sound is
    // coming from.
    function _sourceHint(raw) {
        const s = (raw || "").trim();
        const host = (s.match(/^[a-z][a-z0-9+.-]*:\/\/([^/?#]*)/i) || ["", ""])[1].toLowerCase();
        // googlevideo params survive even when the host got chopped off
        if (host.endsWith("googlevideo.com") || /(^|&)(itag|clen|gir|lmt|fvip|ratebypass|sparams)=/i.test(s))
            return I18n.i18n("Direct YouTube stream");
        if (host !== "")
            return host.replace(/^www\./, "");
        return I18n.i18n("Player published no title");
    }

    property string artUrl: ""

    // When the album art is already shown big as the card background, the small
    // square thumbnail on the left is redundant — hide it so the controls dock
    // gets the room instead. Falls back to showing the thumb if there's no art
    // yet (so art-bg mode without loaded art doesn't look empty).
    readonly property bool artIsBackground: root.configuration.showBg && root.configuration.artBg && artUrl !== ""

    function _refreshArtUrl() {
        const p = root.player;
        if (!p || !root.configuration.showMpris) {
            artUrl = "";
            return;
        }
        if (youtubeArt.status === Image.Ready && youtubeArt.source.toString() !== "") {
            artUrl = youtubeArt.source;
            return;
        }
        const url = root.playerArtUrl;
        if (url !== "")
            artUrl = url;
    }

    // The full YouTube thumbnail replaces the player's cover once it has
    // loaded; until then, or if none loads, the player's cover stays. Square
    // crops the cover anyway, so it keeps the player's cover and fetches nothing.
    readonly property var youtubeThumbnails: hasPlayer && !samplePlayback && (configuration.artYouTubeThumbnail ?? true) && (configuration.artFormat ?? "square") !== "square" ? MediaSource.youtubeThumbnails(mediaUrl) : []
    property int _youtubeAttempt: 0
    onYoutubeThumbnailsChanged: _youtubeAttempt = 0
    Image {
        id: youtubeArt
        visible: false
        asynchronous: true
        cache: true
        sourceSize: Qt.size(4, 4)
        source: root._youtubeAttempt < root.youtubeThumbnails.length ? root.youtubeThumbnails[root._youtubeAttempt] : ""
        onStatusChanged: {
            if (status === Image.Error)
                ++root._youtubeAttempt;
            root._refreshArtUrl();
        }
        onSourceChanged: root._refreshArtUrl()
    }

    // Artwork click opens a transient lightbox outside the card bounds.
    property bool zoomOpen: false
    Loader {
        active: root.zoomOpen
        sourceComponent: ArtworkLightbox {
            view: root
        }
    }
    readonly property bool cardHovered: cardHover.hovered

    // Playback and hover behaviour.
    readonly property bool idleMessage: !hasPlayer && (configuration.idleText ?? false)
    readonly property bool pausedPlayer: hasPlayer && !isPlaying
    // Hosts report the power source; battery saver caps frames and drops glow.
    property bool onBattery: false
    readonly property bool batterySaving: onBattery && (configuration.batterySaver ?? false)
    readonly property bool lifted: !visualizerOnly && layoutMode !== "lyrics" && (configuration.hoverLift ?? false) && cardHovered

    function togglePlayback() {
        const p = player;
        if (!p || p.canTogglePlaying === false)
            return;
        if (p.togglePlaying)
            p.togglePlaying();
        else if (p.playPause)
            p.playPause();
        else if (p.PlayPause)
            p.PlayPause();
    }
    function previousTrack() {
        const p = player;
        if (p && MediaSource.canSkip(p, p.canGoPrevious))
            (p.previous || p.Previous || function () {}).call(p);
    }
    function nextTrack() {
        const p = player;
        if (p && MediaSource.canSkip(p, p.canGoNext))
            (p.next || p.Next || function () {}).call(p);
    }
    function activatePill() {
        if ((configuration.pillClick ?? "popup") === "toggle")
            togglePlayback();
        else
            popupRequested();
    }

    // Queue wheel steps so asynchronous commands adjust the default sink in order.
    property real systemVolume: 0
    property real pendingVolumeStep: 0
    property string volumeCommand: ""
    property int volumeRequestId: 0
    readonly property real displayedVolume: systemVolume
    function resetVolumeGesture() {
        pendingVolumeStep = 0;
        volumeHide.stop();
        volumeOsd.shown = false;
    }
    function sendVolumeStep() {
        if (volumeCommand || pendingVolumeStep === 0 || !volumeWorker.item)
            return;
        const step = Math.max(-1, Math.min(1, pendingVolumeStep));
        pendingVolumeStep -= step;
        const script = decodeURIComponent(Qt.resolvedUrl("../code/system_volume.sh").toString().replace(/^file:\/\//, ""));
        volumeCommand = "bash '" + script.replace(/'/g, "'\\''") + "' " + step.toFixed(4) + " # " + (++volumeRequestId);
        volumeWorker.connectSource(volumeCommand);
        volumeCommandTimeout.restart();
    }
    function scrollSystemVolume(angleDelta, pixelDelta) {
        if (!volumeWheel.enabled)
            return false;
        // A wheel notch is 120 angle units; touchpads can send pixels only.
        const step = pixelDelta !== 0 ? pixelDelta / 40 * 0.04 : angleDelta / 120 * 0.04;
        if (!Number.isFinite(step) || step === 0 || !volumeWorker.item)
            return false;
        pendingVolumeStep += step;
        sendVolumeStep();
        volumeOsd.shown = true;
        volumeHide.restart();
        return true;
    }
    CommandSource {
        id: volumeWorker
        objectName: "volumeWorker"
        sourceComponent: root.systemVolumeCommandSourceComponent
        onNewData: function (source, data) {
            if (source !== root.volumeCommand)
                return;
            volumeCommandTimeout.stop();
            volumeWorker.disconnectSource(source);
            root.volumeCommand = "";
            const output = String(data["stdout"] ?? "").trim();
            const value = Number(output);
            if (output !== "" && Number.isFinite(value) && value >= 0 && value <= 1)
                root.systemVolume = value;
            root.sendVolumeStep();
        }
    }
    Timer {
        id: volumeCommandTimeout
        interval: 3000
        onTriggered: {
            volumeWorker.cancelSource(root.volumeCommand);
            root.volumeCommand = "";
            root.pendingVolumeStep = 0;
            volumeOsd.shown = false;
        }
    }
    // A MouseArea, like the progress bar's wheel seek: Plasma's applet hosts
    // deliver wheel events to it reliably, unlike to a bare WheelHandler. It is
    // the lowest sibling, so the seek bar and cover ring still take the wheel first.
    MouseArea {
        id: volumeWheel
        objectName: "volumeWheel"
        z: -1
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        enabled: !root.visualizerOnly && root.visible && root.shouldShow && !root.zoomOpen && !root.flipped && root.layoutMode !== "lyrics" && (root.configuration.scrollVolume ?? false)
        onEnabledChanged: {
            root.resetVolumeGesture();
        }
        onWheel: wheel => {
            wheel.accepted = root.scrollSystemVolume(wheel.angleDelta.y, wheel.pixelDelta.y);
        }
    }
    Timer {
        id: volumeHide
        interval: 1100
        onTriggered: volumeOsd.shown = false
    }
    // Keep the feedback inside the host bounds so panels cannot clip it.
    Rectangle {
        id: volumeOsd
        objectName: "volumeOsd"
        property bool shown: false
        x: Math.max(0, root.width - width - 3)
        y: root.height * 0.08
        width: 6
        height: root.height * 0.84
        radius: 6
        color: Qt.rgba(0, 0, 0, 0x77 / 255)
        border.color: Qt.rgba(1, 1, 1, 0x26 / 255)
        border.width: 1
        clip: true
        opacity: shown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: 250
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * root.displayedVolume
            color: root.waveColor
        }
    }

    HoverHandler {
        id: cardHover
    }

    readonly property string mediaUrl: String(metadata["xesam:url"] || player?.trackUrl || "")
    readonly property string trackIdentity: String(metadata["mpris:trackid"] || mediaUrl || track) + "\u001f" + track
    readonly property var acousticPeaks: profileLoader.item?.peaks ?? []
    readonly property var trackChapters: chapterModel.chapters
    Loader {
        id: profileLoader
        active: !root.visualizerOnly && !root.samplePlayback && root.visible && root.shouldShow && root.mediaUrl !== "" && ((root.configuration.progressBarStyle ?? 0) === 4 || (root.configuration.showChapters ?? true))
        sourceComponent: TrackProfile {
            wantPeaks: (root.configuration.progressBarStyle ?? 0) === 4
            commandSourceComponent: root.visualizer.commandSourceComponent ?? null
            fileUrl: root.mediaUrl
        }
    }
    ChapterModel {
        id: chapterModel
        metadata: (root.configuration.showChapters ?? true) ? root.metadata : ({})
        localChapters: (root.configuration.showChapters ?? true) ? (profileLoader.item?.chapters ?? []) : []
        duration: root.player ? (root.player.length || root.player.mprisLength || 0) / (root.positionUnitsPerSecond > 0 ? root.positionUnitsPerSecond : (root.player.length || root.player.mprisLength || 0) >= 1000000 ? 1000000 : (root.player.length || root.player.mprisLength || 0) >= 10000 ? 1000 : 1) : 0
    }

    Loader {
        id: lyricsLoader
        active: !root.samplePlayback && root.lyricsEnabled && root.hasPlayer && (!root.trackUnknown || !!root.metadata["xesam:url"])
        sourceComponent: LyricsSource {
            commandSourceComponent: root.visualizer.commandSourceComponent ?? null
            fileUrl: String(root.metadata["xesam:url"] || "")
            language: root.configuration.lyricsLanguage ?? "auto"
            playbackActive: root.visible && root.shouldShow
            karaokeActive: root.visible && root.layoutMode === "lyrics" && !(root.configuration.reducedMotion ?? false)
            player: root.player
            isPlaying: root.isPlaying
            track: root.displayTrack
            artist: root.artist
            album: root.album
            positionUnitsPerSecond: root.positionUnitsPerSecond
            timingOffset: root.configuration.lyricsOffset ?? 0
            visualFrameTime: root.visualFrameTime
        }
    }

    onPlayerChanged: {
        resetVolumeGesture();
        detailsOpen = false;
        zoomOpen = false;
        artUrl = "";
        _refreshArtUrl();
    }
    onPlayerArtUrlChanged: _refreshArtUrl()
    Component.onCompleted: _refreshArtUrl()

    readonly property bool showMpris: configuration.showMpris
    onShowMprisChanged: _refreshArtUrl()

    CardSurface {
        effectMargin: root.surfaceEffectMargin
        objectName: "cardSurface"
        visible: root.shouldShow && !root.visualizerOnly
        backdropSource: root.backdropSource
        anchors.fill: parent
        configuration: root.layoutMode === "lyrics" ? Object.assign({}, root.configuration, {
            artBg: false
        }) : root.configuration
        artUrl: root.artUrl
        hasPlayer: root.hasPlayer
        cardRadius: root.panelForm ? root.height / 2 : root.configuration.bgRadius
        accentColor: root.waveColor
        coverColor1: root.coverColor1
        coverColor2: root.coverColor2
        bass: root.visualizer.bass ?? 0
    }

    Item {
        id: front
        objectName: "playbackFace"
        enabled: !root.flipped && frontTurn.angle === 0
        anchors.fill: parent
        visible: root.shouldShow
        // No clip: text and control shadows may extend beyond the card.
        // The flip turns each face separately and swaps them halfway;
        // backface visibility is unreliable with effects and canvases.
        opacity: Math.abs(frontTurn.angle) < 90 ? 1 : 0
        transform: (root.flipEnabled ? [frontTurn] : []).concat((root.configuration.hoverLift ?? false) ? [liftScale, liftShift] : [])
        Scale {
            id: liftScale
            origin.x: front.width / 2
            origin.y: front.height / 2
            xScale: root.lifted ? 1.01 : 1
            yScale: xScale
            Behavior on xScale {
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }
        }
        Translate {
            id: liftShift
            y: root.lifted ? -3 : 0
            Behavior on y {
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }
        }
        Rotation {
            id: frontTurn
            origin.x: front.width / 2
            origin.y: front.height / 2
            axis.x: 0
            axis.y: 1
            axis.z: 0
            angle: root.flipped ? -180 : 0
            Behavior on angle {
                NumberAnimation {
                    duration: (root.configuration.reducedMotion ?? false) ? 0 : 350
                    easing.type: Easing.InOutCubic
                }
            }
        }

        // Panel forms: hover tint without a card, and a click on the pill.
        Rectangle {
            anchors.fill: parent
            visible: root.panelForm && !root.configuration.showBg && root.cardHovered
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0x14 / 255)
        }
        MouseArea {
            objectName: "pillClickArea"
            anchors.fill: parent
            enabled: root.panelForm
            visible: enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: root.activatePill()
        }

        Loader {
            id: layoutLoader
            objectName: "layoutLoader"
            anchors.fill: parent
            // Dim the content (not the card) while paused.
            opacity: (root.configuration.dimWhenPaused ?? false) && root.pausedPlayer ? 0.55 : 1
            Behavior on opacity {
                NumberAnimation {
                    duration: 300
                }
            }
            sourceComponent: ({
                    visualizer: visualizerLayout,
                    mirrored: mirroredLayout,
                    inline: inlineLayout,
                    hero: heroLayout,
                    stacked: stackedLayout,
                    poster: posterLayout,
                    strip: stripLayout,
                    orbit: orbitLayout,
                    lyrics: lyricsLayout,
                    skyline: skylineLayout,
                    sleeve: sleeveLayout,
                    tape: tapeLayout,
                    needles: needlesLayout,
                    bigtype: bigTypeLayout,
                    flap: flapBoardLayout,
                    pill: pillLayout,
                    pillicon: pillIconLayout
                })[root.layoutMode] ?? classicLayout
        }
    }

    Loader {
        anchors.fill: parent
        active: root.flipEnabled && root.shouldShow
        sourceComponent: Item {
            id: backFace
            enabled: root.flipped && backTurn.angle === 0
            objectName: "flipBack"
            opacity: Math.abs(backTurn.angle) < 90 ? 1 : 0
            transform: Rotation {
                id: backTurn
                origin.x: backFace.width / 2
                origin.y: backFace.height / 2
                axis.x: 0
                axis.y: 1
                axis.z: 0
                angle: root.flipped ? 0 : 180
                Behavior on angle {
                    NumberAnimation {
                        duration: (root.configuration.reducedMotion ?? false) ? 0 : 350
                        easing.type: Easing.InOutCubic
                    }
                }
            }
            TrackDetails {
                anchors.fill: parent
                view: root
                mode: "back"
            }
        }
    }

    // Return stays reachable while the cover hover opens the back.
    Controls.ToolButton {
        objectName: "flipDetailsButton"
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 4
        width: 22
        height: 22
        visible: root.flipEnabled && (root.flipped || (root.configuration.flipInfoButton ?? true)) && root.shouldShow && !root.zoomOpen
        focusPolicy: Qt.StrongFocus
        text: root.flipped ? "×" : "i"
        Accessible.name: root.flipped ? I18n.i18n("Return to playback controls") : I18n.i18n("Show track details")
        Controls.ToolTip.visible: hovered
        Controls.ToolTip.text: Accessible.name
        Controls.ToolTip.delay: 500
        onClicked: root.detailsOpen = !root.detailsOpen
        Keys.onEscapePressed: root.detailsOpen = false
        contentItem: Text {
            text: parent.text
            color: root.textColor
            font.pixelSize: SystemText.px(14)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: width / 2
            color: parent.hovered ? "#55303030" : "#33202020"
            border.color: "#33ffffff"
        }
    }

    readonly property string layoutMode: presentation !== "card" ? presentation : LayoutSizes.mode(configuration)

    Component {
        id: visualizerLayout
        Layouts.LayoutWave {
            objectName: "visualizerOnlyWave"
            view: root
            implicitWidth: 360
            implicitHeight: 200
        }
    }
    Component {
        id: classicLayout
        Layouts.Classic {
            view: root
        }
    }
    Component {
        id: mirroredLayout
        Layouts.Classic {
            view: root
            mirrored: true
        }
    }
    Component {
        id: inlineLayout
        Layouts.Inline {
            view: root
        }
    }
    Component {
        id: heroLayout
        Layouts.Hero {
            view: root
        }
    }
    Component {
        id: stackedLayout
        Layouts.Stacked {
            view: root
        }
    }
    Component {
        id: posterLayout
        Layouts.Poster {
            view: root
        }
    }
    Component {
        id: pillLayout
        Layouts.Pill {
            view: root
        }
    }
    Component {
        id: pillIconLayout
        Layouts.PillIcon {
            view: root
        }
    }
    Component {
        id: lyricsLayout
        Layouts.Lyrics {
            view: root
        }
    }
    Component {
        id: orbitLayout
        Layouts.Orbit {
            view: root
        }
    }
    Component {
        id: stripLayout
        Layouts.Strip {
            view: root
        }
    }
    Component {
        id: skylineLayout
        Layouts.Skyline {
            view: root
        }
    }
    Component {
        id: sleeveLayout
        Layouts.Sleeve {
            view: root
        }
    }
    Component {
        id: tapeLayout
        Layouts.Tape {
            view: root
        }
    }
    Component {
        id: needlesLayout
        Layouts.Needles {
            view: root
        }
    }
    Component {
        id: bigTypeLayout
        Layouts.BigType {
            view: root
        }
    }
    Component {
        id: flapBoardLayout
        Layouts.FlapBoard {
            view: root
        }
    }
}
