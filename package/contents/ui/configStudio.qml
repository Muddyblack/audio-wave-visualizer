import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris
import "studio" as Studio
import "debug"
import "text"
import "../code/PresentationSettings.js" as Presentations
import "../code/SyncWidgets.js" as SyncWidgets
import "studio/Schema.js" as Schema

// Plasma settings page hosting the shared studio. Plasma sets every cfg_*
// property (and its *Default) from main.xml and applies them on OK/Apply, so
// Cancel still reverts. Generated key list: keep in step with main.xml.
// Plasma 6.6 hosts config pages in a Kirigami PageRow and supplies a title.
Kirigami.Page {
    id: root
    padding: 0
    implicitWidth: Kirigami.Units.gridUnit * 60
    implicitHeight: Kirigami.Units.gridUnit * 40

    property string cfg_panelAppearance
    property string cfg_panelAppearanceDefault
    property string cfg_popupAppearance
    property string cfg_popupAppearanceDefault

    property string cfg_customVisualizer
    property string cfg_customVisualizerDefault
    property string cfg_customVisualizers
    property string cfg_customVisualizersDefault
    property string cfg_customProgressBar
    property string cfg_customProgressBarDefault
    property string cfg_customProgressBars
    property string cfg_customProgressBarsDefault
    property string cfg_customButtons
    property string cfg_customButtonsDefault
    property string cfg_customButtonStyles
    property string cfg_customButtonStylesDefault
    property int cfg_visualizerType
    property int cfg_visualizerTypeDefault
    property real cfg_wheelSeekSeconds
    property real cfg_wheelSeekSecondsDefault
    property bool cfg_seekHover
    property bool cfg_seekHoverDefault
    property bool cfg_seekGestures
    property bool cfg_seekGesturesDefault
    property bool cfg_reactiveProgress
    property bool cfg_reactiveProgressDefault
    property bool cfg_showChapters
    property bool cfg_showChaptersDefault
    property int cfg_progressBarStyle
    property int cfg_progressBarStyleDefault
    property int cfg_numBars
    property int cfg_numBarsDefault
    property int cfg_sensitivity
    property int cfg_sensitivityDefault
    property int cfg_framerate
    property int cfg_framerateDefault
    property real cfg_noiseReduction
    property real cfg_noiseReductionDefault
    property string cfg_inputSource
    property string cfg_inputSourceDefault
    property int cfg_lowCutoff
    property int cfg_lowCutoffDefault
    property int cfg_highCutoff
    property int cfg_highCutoffDefault
    property string cfg_frequencyScale
    property string cfg_frequencyScaleDefault
    property real cfg_bassWeight
    property real cfg_bassWeightDefault
    property real cfg_trebleWeight
    property real cfg_trebleWeightDefault
    property int cfg_silenceDecay
    property int cfg_silenceDecayDefault
    property string cfg_inputMethod
    property string cfg_inputMethodDefault
    property bool cfg_showMpris
    property bool cfg_showMprisDefault
    property bool cfg_alwaysVisible
    property bool cfg_alwaysVisibleDefault
    property bool cfg_hideWhenPaused
    property bool cfg_hideWhenPausedDefault
    property bool cfg_useSystemAccent
    property bool cfg_useSystemAccentDefault
    property string cfg_customColor
    property string cfg_customColorDefault
    property real cfg_lineWidth
    property real cfg_lineWidthDefault
    property bool cfg_fillWave
    property bool cfg_fillWaveDefault
    property bool cfg_showBg
    property bool cfg_showBgDefault
    property string cfg_bgColor
    property string cfg_bgColorDefault
    property real cfg_bgRadius
    property real cfg_bgRadiusDefault
    property bool cfg_glowWave
    property bool cfg_glowWaveDefault
    property bool cfg_useSystemText
    property bool cfg_useSystemTextDefault
    property string cfg_customTextColor
    property string cfg_customTextColorDefault
    property string cfg_textStyle
    property string cfg_textStyleDefault
    property string cfg_textStyleColor
    property string cfg_textStyleColorDefault
    property bool cfg_textStyleAutoColor
    property bool cfg_textStyleAutoColorDefault
    property string cfg_controlsColorSource
    property string cfg_controlsColorSourceDefault
    property string cfg_progressColorSource
    property string cfg_progressColorSourceDefault
    property string cfg_customProgressColor
    property string cfg_customProgressColorDefault
    property bool cfg_useSystemControls
    property bool cfg_useSystemControlsDefault
    property string cfg_customControlColor
    property string cfg_customControlColorDefault
    property bool cfg_useSystemDockBg
    property bool cfg_useSystemDockBgDefault
    property string cfg_customDockBgColor
    property string cfg_customDockBgColorDefault
    property bool cfg_artBg
    property bool cfg_artBgDefault
    property real cfg_artBgDim
    property real cfg_artBgDimDefault
    property real cfg_artBgBlur
    property real cfg_artBgBlurDefault
    property real cfg_artBgTransparency
    property real cfg_artBgTransparencyDefault
    property bool cfg_showArtThumb
    property bool cfg_showArtThumbDefault
    property bool cfg_artBgKeepThumb
    property bool cfg_artBgKeepThumbDefault
    property string cfg_layoutMode
    property string cfg_layoutModeDefault
    property bool cfg_autoPillInPanel
    property string cfg_panelDisplayMode
    property string cfg_panelDisplayModeDefault
    property string cfg_panelCardSizing
    property string cfg_panelCardSizingDefault
    property real cfg_panelCardScale
    property real cfg_panelCardScaleDefault
    property string cfg_panelOrientation
    property string cfg_panelOrientationDefault
    property bool cfg_autoPillInPanelDefault
    property string cfg_pillContent
    property string cfg_pillContentDefault
    property bool cfg_pillArt
    property bool cfg_pillArtDefault
    property string cfg_pillEq
    property string cfg_pillEqDefault
    property string cfg_pillProgress
    property string cfg_pillProgressDefault
    property string cfg_pillControls
    property string cfg_pillControlsDefault
    property bool cfg_pillControlsOnHover
    property bool cfg_pillControlsOnHoverDefault
    property int cfg_pillMaxWidth
    property int cfg_pillMaxWidthDefault
    property string cfg_pillClick
    property string cfg_pillPopupTrigger
    property string cfg_pillPopupTriggerDefault
    property string cfg_pillClickDefault
    property string cfg_posterAlign
    property string cfg_posterAlignDefault
    property int cfg_posterLines
    property int cfg_posterLinesDefault
    property bool cfg_posterVizBehind
    property bool cfg_posterVizBehindDefault
    property real cfg_posterVizOpacity
    property real cfg_posterVizOpacityDefault
    property bool cfg_posterClock
    property bool cfg_posterClockDefault
    property string cfg_orbitStyle
    property string cfg_orbitStyleDefault
    property real cfg_orbitReach
    property real cfg_orbitReachDefault
    property bool cfg_orbitRotate
    property bool cfg_orbitRotateDefault
    property bool cfg_orbitCoverPulse
    property bool cfg_orbitCoverPulseDefault
    property string cfg_orbitCenter
    property string cfg_orbitCenterDefault
    property bool cfg_orbitGlowRing
    property bool cfg_orbitGlowRingDefault
    property real cfg_vizVerticalOffset
    property real cfg_vizVerticalOffsetDefault
    property string cfg_vizDirection
    property string cfg_vizDirectionDefault
    property string cfg_vizColorMode
    property string cfg_vizColorModeDefault
    property string cfg_vizPalette
    property string cfg_vizPaletteDefault
    property string cfg_vizCustomColors
    property string cfg_vizCustomColorsDefault
    property string cfg_glowColorMode
    property string cfg_glowColorModeDefault
    property string cfg_glowCustomColors
    property string cfg_glowCustomColorsDefault
    property bool cfg_hueReactive
    property bool cfg_hueReactiveDefault
    property real cfg_bloom
    property real cfg_bloomDefault
    property real cfg_ribbonCurvature
    property real cfg_ribbonCurvatureDefault
    property real cfg_ribbonFullness
    property real cfg_ribbonFullnessDefault
    property string cfg_surfaceStyle
    property string cfg_surfaceStyleDefault
    property real cfg_glassBlur
    property real cfg_glassBlurDefault
    property string cfg_glassTint
    property string cfg_glassTintDefault
    property string cfg_glassTintColor
    property string cfg_glassTintColorDefault
    property string cfg_solidColor
    property string cfg_solidColorDefault
    property bool cfg_compositorGlass
    property bool cfg_compositorGlassDefault
    property real cfg_glassRefraction
    property real cfg_glassRefractionDefault
    property bool cfg_glassSpecular
    property bool cfg_glassSpecularDefault
    property string cfg_cardShadow
    property string cfg_cardShadowDefault
    property bool cfg_edgeHighlight
    property bool cfg_edgeHighlightDefault
    property bool cfg_grain
    property bool cfg_grainDefault
    property bool cfg_bassPulse
    property bool cfg_bassPulseDefault
    property bool cfg_ambientGlow
    property bool cfg_ambientGlowDefault
    property real cfg_ambientGlowRadius
    property real cfg_ambientGlowRadiusDefault
    property real cfg_ambientGlowIntensity
    property real cfg_ambientGlowIntensityDefault
    property string cfg_ambientGlowMode
    property string cfg_ambientGlowModeDefault
    property string cfg_artShape
    property string cfg_artShapeDefault
    property string cfg_artFormat
    property string cfg_artFormatDefault
    property bool cfg_artYouTubeThumbnail
    property bool cfg_artYouTubeThumbnailDefault
    property int cfg_artScale
    property int cfg_artScaleDefault
    property string cfg_artBorder
    property string cfg_artBorderDefault
    property bool cfg_artGlow
    property bool cfg_artGlowDefault
    property bool cfg_artTilt
    property bool cfg_artTiltDefault
    property bool cfg_artReflect
    property bool cfg_artReflectDefault
    property bool cfg_artGrayPaused
    property bool cfg_artGrayPausedDefault
    property string cfg_artFallback
    property string cfg_artFallbackDefault
    property string cfg_artClick
    property string cfg_artClickDefault
    property bool cfg_accentFromArt
    property bool cfg_accentFromArtDefault
    property bool cfg_autoContrast
    property bool cfg_autoContrastDefault
    property string cfg_dockStyle
    property string cfg_dockStyleDefault
    property bool cfg_controlsOnHover
    property bool cfg_controlsOnHoverDefault
    property bool cfg_showSkipButtons
    property bool cfg_showSkipButtonsDefault
    property bool cfg_showShuffleRepeat
    property bool cfg_showShuffleRepeatDefault
    property bool cfg_showTimes
    property bool cfg_showTimesDefault
    property string cfg_timeFormat
    property string cfg_timeFormatDefault
    property int cfg_titleSize
    property int cfg_titleSizeDefault
    property string cfg_textAlign
    property string cfg_textAlignDefault
    property bool cfg_showAlbum
    property bool cfg_showAlbumDefault
    property bool cfg_showSource
    property bool cfg_showSourceDefault
    property bool cfg_showPlayerSwitch
    property bool cfg_showPlayerSwitchDefault
    property bool cfg_marquee
    property bool cfg_marqueeDefault
    property bool cfg_showLyrics
    property bool cfg_showLyricsDefault
    property string cfg_lyricsFontFamily
    property string cfg_lyricsFontFamilyDefault
    property int cfg_lyricsInlineFontSize
    property int cfg_lyricsInlineFontSizeDefault
    property int cfg_lyricsFontSize
    property int cfg_lyricsFontSizeDefault
    property int cfg_lyricsFontWeight
    property int cfg_lyricsFontWeightDefault
    property int cfg_lyricsCurrentWeight
    property int cfg_lyricsCurrentWeightDefault
    property bool cfg_lyricsItalic
    property bool cfg_lyricsItalicDefault
    property real cfg_lyricsLetterSpacing
    property real cfg_lyricsLetterSpacingDefault
    property real cfg_lyricsLineHeight
    property real cfg_lyricsLineHeightDefault
    property string cfg_lyricsAlign
    property string cfg_lyricsAlignDefault
    property string cfg_lyricsHighlight
    property string cfg_lyricsHighlightDefault
    property string cfg_lyricsHighlightColor
    property string cfg_lyricsHighlightColorDefault
    property real cfg_lyricsPastOpacity
    property real cfg_lyricsPastOpacityDefault
    property real cfg_lyricsFutureOpacity
    property real cfg_lyricsFutureOpacityDefault
    property string cfg_lyricsTextStyle
    property string cfg_lyricsTextStyleDefault
    property string cfg_lyricsTextStyleColor
    property string cfg_lyricsTextStyleColorDefault
    property bool cfg_lyricsTextStyleAutoColor
    property bool cfg_lyricsTextStyleAutoColorDefault
    property int cfg_lyricsLineSpacing
    property int cfg_lyricsLineSpacingDefault
    property int cfg_lyricsPadding
    property int cfg_lyricsPaddingDefault
    property int cfg_lyricsMaxWidth
    property int cfg_lyricsMaxWidthDefault
    property bool cfg_lyricsFollow
    property bool cfg_lyricsFollowDefault
    property string cfg_lyricsFollowPosition
    property string cfg_lyricsFollowPositionDefault
    property bool cfg_lyricsShowScrollbar
    property bool cfg_lyricsShowScrollbarDefault
    property bool cfg_lyricsShowHeader
    property bool cfg_lyricsShowHeaderDefault
    property int cfg_lyricsWidth
    property int cfg_lyricsWidthDefault
    property int cfg_lyricsHeight
    property int cfg_lyricsHeightDefault
    property string cfg_lyricsLanguage
    property string cfg_lyricsLanguageDefault
    property string cfg_lyricsReading
    property string cfg_lyricsReadingDefault
    property real cfg_lyricsOffset
    property real cfg_lyricsOffsetDefault
    property bool cfg_flipInfoButton
    property bool cfg_flipInfoButtonDefault
    property string cfg_hoverDetails
    property string cfg_hoverDetailsDefault
    property bool cfg_appleTrackInfo
    property bool cfg_appleTrackInfoDefault
    property bool cfg_onlineTrackInfo
    property bool cfg_onlineTrackInfoDefault
    property bool cfg_detailCustomize
    property bool cfg_detailCustomizeDefault
    property var cfg_detailFields
    property var cfg_detailFieldsDefault
    property bool cfg_idleText
    property bool cfg_idleTextDefault
    property bool cfg_idleAmbient
    property bool cfg_idleAmbientDefault
    property bool cfg_dimWhenPaused
    property bool cfg_dimWhenPausedDefault
    property bool cfg_fadeVizWhenPaused
    property bool cfg_fadeVizWhenPausedDefault
    property bool cfg_hoverLift
    property bool cfg_hoverLiftDefault
    property bool cfg_scrollVolume
    property bool cfg_scrollVolumeDefault
    property string cfg_language
    property string cfg_languageDefault
    property bool cfg_followSystemFont
    property bool cfg_followSystemFontDefault
    property string cfg_gpuDebug
    property string cfg_gpuDebugDefault
    property bool cfg_reducedMotion
    property bool cfg_reducedMotionDefault
    property bool cfg_batterySaver
    property bool cfg_batterySaverDefault
    property bool cfg_simpleRender
    property bool cfg_simpleRenderDefault
    property bool cfg_liveApply
    property bool cfg_liveApplyDefault
    property bool cfg_autoDailyLook
    property bool cfg_autoDailyLookDefault
    property string cfg_dailyLookApplied
    property string cfg_dailyLookAppliedDefault
    property string cfg_lockedParts
    property string cfg_lockedPartsDefault
    property string cfg_favoritePresets
    property string cfg_favoritePresetsDefault
    property string cfg_userPresets
    property string cfg_userPresetsDefault
    property string cfg_dockMode
    property string cfg_dockModeDefault
    property real cfg_dockMargin
    property real cfg_dockMarginDefault
    property real cfg_barHeight
    property real cfg_barHeightDefault
    property bool cfg_widthExpansion
    property bool cfg_widthExpansionDefault
    property string cfg_dockPosition
    property string cfg_dockPositionDefault

    property var configKeys: []
    readonly property var draft: configValues(false)
    readonly property var defaults: configValues(true)

    readonly property bool panelHost: plasmoid.formFactor === PlasmaCore.Types.Horizontal || plasmoid.formFactor === PlasmaCore.Types.Vertical
    // Outside a panel the card is the desktop widget; the pill stays editable so it can be set up before it is placed.
    property bool editingPopup: !panelHost
    readonly property string editingTarget: editingPopup ? (panelHost ? "popup" : "desktop") : "panel"
    readonly property var editingDraft: Presentations.resolve(draft, editingTarget)
    readonly property var editingDefaults: Presentations.resolve(defaults, editingTarget)

    // Reading each cfg_ property here keeps both snapshots reactive to Plasma.
    function configValues(useDefaults) {
        const values = {};
        for (const key of configKeys)
            values[key] = root["cfg_" + key + (useDefaults ? "Default" : "")];
        return values;
    }

    property var savedDraft: null
    property var history: []
    property bool isReverting: false

    readonly property bool hasChanges: {
        if (!root.savedDraft)
            return false;
        for (const key in root.savedDraft) {
            const cur = root.draft[key];
            const base = root.savedDraft[key];
            if (cur !== base) {
                if (Array.isArray(cur) || Array.isArray(base)) {
                    if (JSON.stringify(cur) !== JSON.stringify(base))
                        return true;
                } else {
                    return true;
                }
            }
        }
        return false;
    }

    // Shows the choice in the studio; closing hands the catalog back to the widget.
    CatalogLoader {
        preview: true
        language: root.cfg_language
        commandSourceComponent: Component {
            PlasmaCommandSource {}
        }
    }
    Component.onCompleted: {
        GpuDebug.apply(cfg_gpuDebug ?? "");
        SystemText.follow = cfg_followSystemFont;
        // Enumerate outside a binding: Qt can evaluate unrelated getters while
        // listing QObject properties, including draft and defaults themselves.
        configKeys = Object.keys(root).filter(key => key.startsWith("cfg_") && key.endsWith("Default")).map(key => key.slice(4, -7));
        snapshotBaseline();
    }

    function snapshotBaseline() {
        const snap = {};
        for (const key in root.draft)
            snap[key] = root.draft[key];
        root.savedDraft = snap;
        root.history = [];
    }

    // Plasma calls this hook when Apply or OK saves the cfg_ properties.
    function saveConfig() {
        snapshotBaseline();
    }

    function discard() {
        if (root.savedDraft) {
            root.isReverting = true;
            root.assign(root.savedDraft);
            root.history = [];
            root.isReverting = false;
        }
    }

    // Plasma's footer wording: Defaults restores the shipped values, Reset
    // undoes what Apply has not saved yet.
    function restoreDefaults() {
        root.assign(Presentations.edit(root.draft, Schema.restoreDefaults(root.editingDefaults, root.editingDraft), root.editingTarget));
    }

    // Apply instantly: every change is written to the widget's settings for
    // real, as if Apply had been pressed. Reset goes back to how the window
    // was when it opened (savedDraft), and Cancel keeps what was applied.
    function applyInstantly() {
        for (const key in root.draft) {
            const current = plasmoid.configuration[key];
            if (current !== undefined && !root.sameValue(root.draft[key], current))
                plasmoid.configuration[key] = root.draft[key];
        }
        root.savedInstantly();
    }
    // Plasma rechecks its Apply button and its unsaved changes prompt when a cfg_
    // value changes, which is before the save above, and when this changes.
    property bool unsavedChanges: false
    function savedInstantly() {
        plasmoid.configuration.writeConfig?.();
        root.unsavedChangesChanged();
    }

    function undo() {
        if (root.history.length > 0) {
            root.isReverting = true;
            const prev = root.history.pop();
            root.assign(prev);
            root.isReverting = false;
        } else if (root.savedDraft) {
            discard();
        }
    }

    function sameValue(a, b) {
        return Array.isArray(a) || Array.isArray(b) ? JSON.stringify(a) === JSON.stringify(b) : String(a) === String(b);
    }

    function assign(next) {
        if (!root.isReverting) {
            const snap = {};
            for (const key in root.draft)
                snap[key] = root.draft[key];
            root.history.push(snap);
            if (root.history.length > 30)
                root.history.shift();
        }
        for (const key in next) {
            const property = "cfg_" + key;
            if (root[property] === undefined)
                continue;
            if (!root.sameValue(next[key], root[property]))
                root[property] = next[key];
        }
    }

    // Diagnostics only: see debug/GpuDebug.qml.
    onCfg_gpuDebugChanged: GpuDebug.apply(cfg_gpuDebug ?? "")
    // Schema.PREFERENCE_KEYS save at once, so they never count as unsaved.
    function savePreference(key, value) {
        if (plasmoid.configuration[key] !== value) {
            plasmoid.configuration[key] = value;
            savedInstantly();
        }
        if (savedDraft && savedDraft[key] !== value)
            savedDraft = Object.assign({}, savedDraft, {
                [key]: value
            });
    }
    onCfg_languageChanged: savePreference("language", cfg_language)
    onCfg_liveApplyChanged: savePreference("liveApply", cfg_liveApply)
    onCfg_lockedPartsChanged: savePreference("lockedParts", cfg_lockedParts)
    onCfg_followSystemFontChanged: SystemText.follow = cfg_followSystemFont

    PlasmaCommandSource {
        id: doctor
        property var done: null
        onNewData: (source, data) => {
            if (doctor.done)
                doctor.done(data["stdout"] || "");
            doctor.done = null;
            disconnectSource(source);
        }
    }

    Mpris.Mpris2Model {
        id: previewMpris
    }
    VisualizerCore {
        id: previewAudio
        // Preview the selected effects while keeping the applied capture source.
        // Draft audio settings must not restart the live widget's shared feeder.
        configuration: {
            const preview = Object.assign({}, root.editingDraft);
            for (const key of ["numBars", "sensitivity", "framerate", "noiseReduction", "inputSource", "lowCutoff", "highCutoff", "inputMethod"])
                if (plasmoid.configuration[key] !== undefined)
                    preview[key] = plasmoid.configuration[key];
            return preview;
        }
        active: studio.livePreview && studio.onScreen
        plasmoidVisible: active
        commandSourceComponent: Component {
            PlasmaCommandSource {}
        }
    }

    PlasmaCommandSource {
        id: syncAll
        property string status: ""
        onNewData: (source, data) => {
            const count = parseInt(String(data["stdout"] || "").trim());
            status = data["exit code"] === 0 && !isNaN(count) ? (count === 0 ? I18n.i18n("No other widgets found") : I18n.i18np("Copied to %1 other widget", "Copied to %1 other widgets", count)) : I18n.i18n("Could not reach Plasma");
            disconnectSource(source);
            statusReset.restart();
        }
        Timer {
            id: statusReset
            interval: 4000
            onTriggered: syncAll.status = ""
        }
    }

    // Placement (monitor, position, size) stays with each widget.
    function copyToAllWidgets() {
        const plugin = plasmoid.metaData?.pluginId || /plasmoids\/([^\/]+)\//.exec(Qt.resolvedUrl("."))?.[1] || "";
        syncAll.connectSource(SyncWidgets.command(plugin, plasmoid.id, SyncWidgets.values(root.draft, Schema.PLACEMENT_KEYS)));
    }

    Component {
        id: presentationTools
        Row {
            spacing: 8
            Studio.StudioSeg {
                objectName: "presentationTarget"
                width: implicitWidth
                options: [[false, I18n.noop("Panel pill")], [true, I18n.noop("Card / popup")]]
                value: root.editingPopup
                onActivated: value => root.editingPopup = value
            }
            Studio.StudioButton {
                objectName: "syncAppearance"
                compact: true
                text: root.editingPopup ? I18n.i18n("Use pill look") : I18n.i18n("Use popup look")
                tooltip: I18n.i18n("Copy the other design into this one: colours, artwork, visualizer and progress styles. The pill enables the copied effects. Each view keeps its layout and playback controls. Apply saves; Reset undoes.")
                onClicked: root.assign(Presentations.syncAppearance(root.draft, root.editingPopup ? "panel" : "popup"))
            }
            Studio.StudioButton {
                objectName: "syncAllWidgets"
                compact: true
                text: syncAll.status || I18n.i18n("Copy to all widgets")
                tooltip: I18n.i18n("Copy these settings, including both panel designs, to every other copy of this widget, such as one per monitor. Each keeps its own monitor and position. Apply here first; the others change immediately and cannot be undone.")
                onClicked: root.copyToAllWidgets()
            }
        }
    }

    // Plasma draws OK, Apply and Cancel in its own footer row, with empty space
    // on the left. Defaults, Reset and Apply instantly go into that space, as
    // in System Settings, so the dialog keeps a single button row. Hosts
    // without that row (other shells) get them in a bar of their own.
    readonly property Item hostFooter: Window.window ? findHostFooter() : null
    function findHostFooter() {
        for (let item = root.parent; item; item = item.parent) {
            const pane = item.footer;
            if (pane?.contentItem && pane.leftPadding !== undefined && Array.from(pane.contentItem.children).some(child => child.icon?.name === "dialog-ok"))
                return pane;
        }
        return null;
    }
    // The host's buttons move right by exactly the room these controls take.
    function reserveHostFooter() {
        if (hostFooter)
            hostFooter.leftPadding = hostFooter.padding + footerRow.implicitWidth + Kirigami.Units.largeSpacing;
    }
    onHostFooterChanged: reserveHostFooter()
    Component.onDestruction: if (hostFooter)
        hostFooter.leftPadding = undefined

    QQC2.ToolBar {
        id: footerBar
        objectName: "settingsFooter"
        visible: !root.hostFooter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        position: QQC2.ToolBar.Footer
        contentItem: Item {
            implicitHeight: footerRow.implicitHeight
        }
    }

    RowLayout {
        id: footerRow
        objectName: "settingsFooterRow"
        parent: root.hostFooter ?? footerBar.contentItem
        anchors.left: parent.left
        anchors.leftMargin: root.hostFooter ? root.hostFooter.padding : 0
        anchors.verticalCenter: parent.verticalCenter
        width: root.hostFooter ? implicitWidth : parent.width
        spacing: Kirigami.Units.smallSpacing
        onImplicitWidthChanged: root.reserveHostFooter()

        QQC2.Button {
            objectName: "resetToDefaults"
            icon.name: "kt-restore-defaults"
            text: I18n.i18n("Defaults")
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: 500
            QQC2.ToolTip.text: I18n.i18n("Restore every setting to its default. Apply to keep it; Reset undoes it. Saved presets are kept.")
            onClicked: root.restoreDefaults()
        }
        QQC2.Button {
            objectName: "discardSettings"
            icon.name: "edit-undo"
            text: I18n.i18nc("undo the changes that are not applied yet", "Reset")
            enabled: root.hasChanges
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: 500
            QQC2.ToolTip.text: I18n.i18n("Discard unapplied changes")
            onClicked: root.discard()
        }
        Item {
            Layout.fillWidth: !root.hostFooter
            Layout.preferredWidth: root.hostFooter ? Kirigami.Units.largeSpacing : 0
        }
        QQC2.Switch {
            objectName: "liveApplySwitch"
            text: I18n.i18n("Apply instantly")
            checked: root.cfg_liveApply
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: 500
            QQC2.ToolTip.text: I18n.i18n("Apply every change as you make it, without pressing Apply. Reset goes back to how it was when you opened this window.")
            onToggled: root.cfg_liveApply = checked
        }
    }

    Studio.Studio {
        id: studio
        objectName: "settingsStudio"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: footerBar.visible ? footerBar.top : parent.bottom
        presentationTarget: root.editingTarget
        toolbarExtra: presentationTools

        commandSourceComponent: Component {
            PlasmaCommandSource {}
        }
        env: "kde"
        draft: root.editingDraft
        defaults: root.editingDefaults
        canDiscard: root.hasChanges
        previewAccent: Kirigami.Theme.highlightColor
        liveVisualizer: previewAudio
        livePlayer: previewMpris.currentPlayer
        livePositionUnitsPerSecond: 1000000
        liveIsPlaying: previewMpris.currentPlayer?.playbackStatus === Mpris.PlaybackStatus.Playing
        diagnosticsRunner: done => {
            doctor.done = done;
            doctor.connectSource("'" + Qt.resolvedUrl("../code/doctor.sh").toString().replace(/^file:\/\//, "") + "'");
        }
        onPreviewPopupRequested: root.editingPopup = true
        onEdited: next => root.assign(Presentations.edit(root.draft, next, root.editingTarget))
        onUndo: root.undo()
        onDraftSettled: if (root.cfg_liveApply)
            root.applyInstantly()
    }
}
