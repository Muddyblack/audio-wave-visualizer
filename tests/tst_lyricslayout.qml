import QtQuick
import QtTest
import "../package/contents/ui/layouts" as Layouts
import "../package/contents/ui/text"

TestCase {
    id: testCase
    name: "LyricsLayout"
    when: windowShown
    visible: true
    width: 420
    height: 360
    QtObject {
        id: view
        property var configuration: ({
                layoutMode: "lyrics",
                showMpris: true,
                titleSize: 14,
                reducedMotion: true
            })
        property var lyricLines: []
        function setLyricsOffset(value) {
            configuration = Object.assign({}, configuration, {
                lyricsOffset: value
            });
        }
        property real lyricPosition: 1.5
        property int lyricIndex: 5
        property string lyricStatus: "ready"
        property string lyricNotice: ""
        property color textColor: "white"
        property string defaultFontFamily: Qt.application.font.family
        property bool softTextEdge: false
        property bool cardHovered: false
        property color lyricsEdgeColor: configuration.lyricsTextStyleColor ?? "#101318"
        function edgeStyle(mode) {
            return mode === "outline" ? Text.Outline : mode === "shadow" ? Text.Raised : Text.Normal;
        }
        function edgeInk(edgeColor) {
            return edgeColor;
        }
    }
    Layouts.Lyrics {
        id: subject
        width: 380
        height: 320
        view: view
    }
    function init() {
        failOnWarning(/TypeError|ReferenceError|Unable|Binding loop/);
        view.configuration = {
            layoutMode: "lyrics",
            showMpris: true,
            reducedMotion: true
        };
        subject.following = true;
        subject.width = 380;
        subject.height = 320;
        view.lyricIndex = 5;
        view.lyricNotice = "";
        view.lyricLines = Array.from({
            length: 20
        }, (_, i) => ({
                    time: i * 5,
                    text: "A line of lyrics with room to breathe " + i
                }));
        waitForRendering(subject);
    }
    function test_nudgeControlsAndShortcuts() {
        mouseClick(findChild(subject, "lyricsOffsetPlus"));
        compare(view.configuration.lyricsOffset, 0.1);
        compare(findChild(subject, "lyricsOffsetReset").text, "+100 ms");
        keyClick(Qt.Key_Minus);
        compare(view.configuration.lyricsOffset, 0);
        keyClick(Qt.Key_Plus);
        compare(view.configuration.lyricsOffset, 0.1);
        mouseClick(findChild(subject, "lyricsOffsetReset"));
        compare(view.configuration.lyricsOffset, 0);
        view.configuration.lyricsOffset = 10;
        subject.nudge(1);
        compare(view.configuration.lyricsOffset, 10);
        view.configuration.lyricsOffset = -10;
        subject.nudge(-1);
        compare(view.configuration.lyricsOffset, -10);
    }
    function test_timingPillAppearsWhenNeeded() {
        const pill = findChild(subject, "lyricsTimingControls");
        view.cardHovered = false;
        mouseMove(subject, 5, 5);
        tryCompare(pill, "opacity", 0, 3000);
        view.cardHovered = true;
        tryCompare(pill, "opacity", 1);
        view.cardHovered = false;
        tryCompare(pill, "opacity", 0);
        subject.nudge(1);
        tryCompare(pill, "opacity", 1, 1000, "A keyboard change shows its value");
        compare(findChild(pill, "lyricsOffsetReset").text, "+100 ms");
    }
    function test_karaokeAndSubtitles() {
        view.lyricIndex = 0;
        view.lyricLines = [
            {
                time: 1,
                text: "Hello world",
                words: [
                    {
                        start: 0,
                        length: 5,
                        time: 1,
                        end: 2
                    }
                ],
                translation: "Bonjour",
                romanized: "Reading"
            }
        ];
        waitForRendering(subject);
        wait(30);
        compare(findChild(subject, "lyricsSubtitle_0").text, "Reading\nBonjour");
        verify(findChild(subject, "lyricsVerse_0") !== null);
        view.lyricPosition = 0;
        waitForRendering(subject);
        view.lyricPosition = 3;
        waitForRendering(subject);
    }
    function test_typographyAndHighlight() {
        view.lyricIndex = 0;
        view.configuration = Object.assign({}, view.configuration, {
            lyricsFontSize: 30,
            lyricsCurrentWeight: 700,
            lyricsItalic: true,
            lyricsLetterSpacing: 1.2,
            lyricsLineHeight: 1.5,
            lyricsAlign: "right",
            lyricsHighlight: "custom",
            lyricsHighlightColor: "#ff8800",
            lyricsTextStyle: "outline",
            lyricsTextStyleColor: "#000000",
            lyricsFutureOpacity: 0.3,
            lyricsLineSpacing: 24,
            lyricsPadding: 26
        });
        waitForRendering(subject);
        const first = findChild(subject, "lyricsVerse_0");
        verify(first !== null);
        // Lyrics use the shared system-font scaling, including its bounds.
        compare(first.font.pixelSize, SystemText.px(30));
        compare(first.font.weight, 700);
        compare(first.font.italic, true);
        compare(first.horizontalAlignment, Text.AlignRight);
        compare(first.color, "#ff8800");
        compare(first.style, Text.Outline);
        compare(first.lineHeight, 1.5);
        compare(findChild(subject, "lyricsDocument").spacing, 24);
        compare(findChild(subject, "lyricsDocument").x, 26);
    }
    function test_followPreferenceAndPosition() {
        view.configuration = Object.assign({}, view.configuration, {
            lyricsFollow: false
        });
        waitForRendering(subject);
        wait(60);
        const document = findChild(subject, "lyricsDocument");
        compare(subject.following, false);
        const before = document.contentY;
        view.lyricIndex = 10;
        wait(40);
        compare(document.contentY, before, "Disabled following must not move the document");
        verify(!findChild(subject, "lyricsFollowButton").visible);
        view.configuration = Object.assign({}, view.configuration, {
            lyricsFollow: true,
            lyricsFollowPosition: "top"
        });
        tryCompare(subject, "following", true);
        waitForRendering(subject);
        subject.followCurrent();
        const top = document.contentY;
        view.configuration = Object.assign({}, view.configuration, {
            lyricsFollowPosition: "bottom"
        });
        tryVerify(() => document.contentY < top);
    }
    function test_followAndReadAhead() {
        const document = findChild(subject, "lyricsDocument");
        verify(document.contentY > 0);
        const before = document.contentY;
        view.lyricIndex = 10;
        tryVerify(() => document.contentY > before);
        mouseDrag(document, 150, 180, 0, -70, Qt.LeftButton, Qt.NoModifier, 200);
        tryCompare(subject, "following", false);
        document.cancelFlick();
        const scrolled = document.contentY;
        view.lyricIndex = 15;
        wait(30);
        compare(document.contentY, scrolled, "Playback must not interrupt manual reading");
        mouseClick(findChild(subject, "lyricsFollowButton"));
        compare(subject.following, true);
        verify(document.contentY > scrolled);
    }
    function test_wrappingAndEmptyState() {
        subject.width = 240;
        view.lyricIndex = 0;
        verify(waitForRendering(subject));
        const first = findChild(subject, "lyricsVerse_0");
        verify(first !== null);
        verify(first.implicitHeight > first.font.pixelSize * 2, "Long lines wrap instead of truncating");
        view.lyricLines = [];
        view.lyricStatus = "missing";
        const empty = findChild(subject, "lyricsEmptyState");
        verify(empty.visible);
        verify(empty.text.indexOf("No synced lyrics") >= 0);
        view.lyricNotice = "Install Python 3 to load local lyrics";
        compare(empty.text, view.lyricNotice);
    }
    function test_dependencyNoticeWithLyrics() {
        view.lyricNotice = "Install Python mutagen for embedded ID3 lyrics";
        const notice = findChild(subject, "lyricsDependencyNotice");
        verify(notice.visible);
        compare(notice.text, view.lyricNotice);
    }
}
