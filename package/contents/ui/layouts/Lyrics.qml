pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as Controls
import "../../code/Layouts.js" as Layouts
import ".." as Shared
import "../text"

// A reading surface: the whole synced lyric, with playback following the verse.
FocusScope {
    id: root
    required property var view
    readonly property var cfg: view.configuration
    readonly property bool autoFollow: cfg.lyricsFollow ?? true
    readonly property string followPosition: cfg.lyricsFollowPosition ?? "center"
    readonly property real padding: Math.max(0, Math.min(48, cfg.lyricsPadding ?? 18, width / 4, height / 4))
    readonly property string fontFamily: cfg.lyricsFontFamily || view.defaultFontFamily
    readonly property int textSize: Math.max(12, Math.min(48, cfg.lyricsFontSize ?? 22))
    readonly property int alignment: (cfg.lyricsAlign ?? "left") === "center" ? Text.AlignHCenter : cfg.lyricsAlign === "right" ? Text.AlignRight : Text.AlignLeft
    property bool following: autoFollow
    property bool resetReadingPosition: false
    onAutoFollowChanged: {
        following = autoFollow;
        reposition.restart();
    }
    onFollowPositionChanged: reposition.restart()
    implicitWidth: Layouts.size(cfg)[0]
    implicitHeight: Layouts.size(cfg)[1]

    function setOffset(value) {
        timingShown.restart();
        if (typeof view.setLyricsOffset === "function")
            view.setLyricsOffset(value);
        else
            cfg.lyricsOffset = value;
    }
    function nudge(direction) {
        setOffset(Math.max(-10, Math.min(10, Math.round(((cfg.lyricsOffset ?? 0) + direction * 0.1) * 10) / 10)));
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Plus || event.key === Qt.Key_Equal) {
            nudge(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Minus) {
            nudge(-1);
            event.accepted = true;
        }
    }
    TapHandler {
        onTapped: root.forceActiveFocus()
    }

    function followCurrent() {
        if (following && lines.count > 0)
            lines.positionViewAtIndex(Math.max(0, view.lyricIndex), followPosition === "top" ? ListView.Beginning : followPosition === "bottom" ? ListView.End : ListView.Center);
    }
    // Owned by the layout, so pending work is cancelled when a preview closes.
    Timer {
        id: reposition
        interval: 0
        onTriggered: {
            if (root.following)
                root.followCurrent();
            else if (root.resetReadingPosition && lines.count > 0)
                lines.positionViewAtIndex(0, ListView.Beginning);
            root.resetReadingPosition = false;
        }
    }

    Text {
        id: heading
        objectName: "lyricsHeading"
        visible: root.cfg.lyricsShowHeader ?? false
        x: root.padding
        y: root.padding
        width: Math.max(0, parent.width - root.padding * 2)
        text: [root.view.displayTrack || "", root.view.artist || ""].filter(Boolean).join(" · ")
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: root.fontFamily
        font.pixelSize: SystemText.px(13)
        font.weight: Font.Medium
        horizontalAlignment: root.alignment
        color: root.view.textColor
        renderType: Text.CurveRendering ?? Text.QtRendering
        opacity: 0.75
    }

    ListView {
        id: lines
        objectName: "lyricsDocument"
        anchors.fill: parent
        anchors.margins: root.padding
        anchors.bottomMargin: root.padding + timingControls.height + 4
        anchors.topMargin: root.padding + (heading.visible ? heading.implicitHeight + 12 : 0)
        clip: true
        model: root.view.lyricLines
        spacing: Math.max(0, Math.min(40, root.cfg.lyricsLineSpacing ?? 12))
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: root.view.lyricIndex
        // Space around the first/last verse lets either sit in the centre.
        header: Item {
            height: lines.height
            width: 1
        }
        footer: Item {
            height: lines.height
            width: 1
        }
        onMovementStarted: root.following = false
        onCurrentIndexChanged: reposition.restart()
        onCountChanged: {
            root.following = root.autoFollow;
            root.resetReadingPosition = !root.autoFollow;
            reposition.restart();
        }
        onWidthChanged: reposition.restart()
        onHeightChanged: reposition.restart()
        Controls.ScrollBar.vertical: Controls.ScrollBar {
            policy: (root.cfg.lyricsShowScrollbar ?? true) ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
        }
        delegate: Item {
            id: verse
            required property var modelData
            required property int index
            width: lines.width
            readonly property bool timed: index === lines.currentIndex && (modelData.words || []).length > 0
            readonly property color highlight: root.cfg.lyricsHighlight === "custom" ? root.cfg.lyricsHighlightColor : root.cfg.lyricsHighlight === "accent" ? (root.view.waveColor ?? root.view.textColor) : root.view.textColor
            height: verseText.implicitHeight + (subtitle.visible ? subtitle.implicitHeight + 4 : 0)
            Shared.TextEdge {
                target: verseText
                mode: root.view.softTextEdge ? root.cfg.lyricsTextStyle : "none"
                edgeColor: root.view.lyricsEdgeColor
            }
            Text {
                id: verseText
                objectName: "lyricsVerse_" + parent.index
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(1, Math.min(parent.width - 16, root.cfg.lyricsMaxWidth ?? 600))
                text: parent.modelData.text || "♪"
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                horizontalAlignment: root.alignment
                font.family: root.fontFamily
                font.pixelSize: SystemText.px(root.textSize)
                font.weight: parent.index === lines.currentIndex ? (root.cfg.lyricsCurrentWeight ?? Font.DemiBold) : (root.cfg.lyricsFontWeight ?? Font.Normal)
                font.italic: root.cfg.lyricsItalic ?? false
                font.letterSpacing: root.cfg.lyricsLetterSpacing ?? 0
                renderType: Text.CurveRendering ?? Text.QtRendering
                lineHeight: Math.max(1, Math.min(2, root.cfg.lyricsLineHeight ?? 1.25))
                color: verse.timed ? Qt.rgba(root.view.textColor.r, root.view.textColor.g, root.view.textColor.b, 0.35) : verse.index !== lines.currentIndex ? root.view.textColor : verse.highlight
                style: root.view.edgeStyle(root.cfg.lyricsTextStyle)
                styleColor: root.view.edgeInk(root.view.lyricsEdgeColor)
                opacity: parent.index === lines.currentIndex ? 1 : Math.max(0.1, Math.min(1, parent.index < lines.currentIndex ? (root.cfg.lyricsPastOpacity ?? 0.55) : (root.cfg.lyricsFutureOpacity ?? 0.55)))
                onImplicitHeightChanged: reposition.restart()
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.cfg.reducedMotion ? 0 : 180
                    }
                }
            }
            Loader {
                anchors.fill: verseText
                active: verse.timed
                sourceComponent: Shared.KaraokeFill {
                    textItem: verseText
                    words: verse.modelData.words || []
                    position: root.view.lyricPosition ?? 0
                    highlight: verse.highlight
                    reducedMotion: root.cfg.reducedMotion ?? false
                }
            }
            Text {
                id: subtitle
                objectName: "lyricsSubtitle_" + verse.index
                anchors.top: verseText.bottom
                anchors.topMargin: 4
                anchors.horizontalCenter: verseText.horizontalCenter
                width: verseText.width
                text: [root.cfg.lyricsReading === "off" ? "" : root.cfg.lyricsReading === "kana" ? verse.modelData.reading : verse.modelData.romanized, verse.modelData.translation].filter(Boolean).join("\n")
                visible: text !== ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                horizontalAlignment: root.alignment
                font.family: root.fontFamily
                font.pixelSize: SystemText.px(Math.max(12, root.textSize * 0.65))
                color: root.view.textColor
                opacity: 0.7
                onImplicitHeightChanged: reposition.restart()
            }
        }
    }

    // Timing: one quiet pill in the card's own ink, there when the pointer is
    // over the card and for a moment after a keyboard change.
    component TimingButton: Item {
        id: timingButton
        property string text: ""
        property string tip: ""
        signal clicked
        implicitWidth: Math.max(22, timingLabel.implicitWidth + 10)
        implicitHeight: 20
        Accessible.role: Accessible.Button
        Accessible.onPressAction: clicked()
        Controls.ToolTip.visible: timingArea.containsMouse
        Controls.ToolTip.text: tip
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: root.view.textColor
            opacity: 0.14
            visible: timingArea.containsMouse
        }
        Text {
            id: timingLabel
            anchors.centerIn: parent
            text: timingButton.text
            textFormat: Text.PlainText
            color: root.view.textColor
            opacity: timingArea.containsMouse ? 1 : 0.75
            font.family: root.view.defaultFontFamily
            font.pixelSize: SystemText.px(10, 12)
            font.features: ({
                    "tnum": 1
                })
        }
        MouseArea {
            id: timingArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                timingButton.clicked();
                root.forceActiveFocus();
            }
        }
    }
    Rectangle {
        id: timingControls
        objectName: "lyricsTimingControls"
        readonly property color ink: root.view.textColor
        readonly property bool wanted: root.view.cardHovered || timingHover.hovered || timingShown.running
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: 6
        width: timingRow.implicitWidth + 4
        height: timingRow.implicitHeight + 4
        radius: height / 2
        color: Qt.rgba(ink.r, ink.g, ink.b, 0.1)
        border.color: Qt.rgba(ink.r, ink.g, ink.b, 0.12)
        visible: lines.count > 0
        opacity: wanted ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }
        HoverHandler {
            id: timingHover
        }
        Timer {
            id: timingShown
            interval: 1500
        }
        Row {
            id: timingRow
            anchors.centerIn: parent
            TimingButton {
                objectName: "lyricsOffsetMinus"
                text: "−"
                tip: I18n.i18n("Delay lyrics 100 ms (−)")
                Accessible.name: I18n.i18n("Delay lyrics by 100 milliseconds")
                onClicked: root.nudge(-1)
            }
            TimingButton {
                objectName: "lyricsOffsetReset"
                text: ((root.cfg.lyricsOffset ?? 0) >= 0 ? "+" : "") + Math.round((root.cfg.lyricsOffset ?? 0) * 1000) + " ms"
                tip: I18n.i18n("Reset timing; positive values show lyrics earlier")
                Accessible.name: I18n.i18n("Reset lyrics timing offset")
                onClicked: root.setOffset(0)
            }
            TimingButton {
                objectName: "lyricsOffsetPlus"
                text: "+"
                tip: I18n.i18n("Advance lyrics 100 ms (+)")
                Accessible.name: I18n.i18n("Advance lyrics by 100 milliseconds")
                onClicked: root.nudge(1)
            }
        }
    }

    Controls.Button {
        objectName: "lyricsFollowButton"
        visible: root.autoFollow && !root.following && lines.count > 0
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: timingControls.height + 8
        text: I18n.i18n("Follow current line")
        onClicked: {
            root.following = true;
            root.followCurrent();
        }
    }

    Text {
        objectName: "lyricsEmptyState"
        anchors.centerIn: parent
        width: Math.max(0, parent.width - 40)
        visible: lines.count === 0
        text: {
            if (root.view.lyricNotice)
                return root.view.lyricNotice;
            switch (root.view.lyricStatus) {
            case "idle":
                return I18n.i18n("Play a song to see its lyrics");
            case "metadata":
                return I18n.i18n("Waiting for the song title and artist…");
            case "loading":
                return I18n.i18n("Finding lyrics…");
            case "error":
                return I18n.i18n("Couldn't load lyrics");
            default:
                return I18n.i18n("No synced lyrics available for this song");
            }
        }
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        font.family: root.fontFamily
        font.pixelSize: SystemText.px(15)
        renderType: Text.CurveRendering ?? Text.QtRendering
        color: root.view.textColor
        opacity: 0.75
    }

    Text {
        objectName: "lyricsDependencyNotice"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: timingControls.visible ? timingControls.top : parent.bottom
        anchors.margins: root.padding
        visible: lines.count > 0 && !!root.view.lyricNotice
        text: root.view.lyricNotice || ""
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        font.family: root.fontFamily
        font.pixelSize: SystemText.px(12)
        color: root.view.textColor
    }
}
