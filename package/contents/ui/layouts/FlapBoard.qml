import QtQuick
import QtQuick.Layouts
import "../../code/SceneDraw.js" as SceneDraw
import ".."

// A station board. Letters flip through the alphabet when the track changes;
// the bottom row shows the levels.
Scene {
    id: root
    readonly property int columns: SceneDraw.COLUMNS
    readonly property string extra: (cfg.showLyrics ?? false) && view.lyricDisplayLine !== "" ? view.lyricDisplayLine : (cfg.showAlbum ?? false) ? view.album : ""
    readonly property var text: SceneDraw.flapText(title, artist, extra, columns)
    readonly property string key: text.map(row => row.join("")).join("\n")
    readonly property var times: SceneDraw.flapTimes((cfg.showTimes ?? true) && clock.lengthValue > 0 ? clock.elapsedText + " – " + (cfg.timeFormat === "remaining" ? clock.remainingText : clock.totalText) : "", source, columns)
    property var before: []
    property var turns: []
    readonly property bool flipping: turns.some(turn => turn > 0)

    onKeyChanged: {
        const after = [].concat(...text);
        turns = still || !before.length ? [] : SceneDraw.flapTurns(before, after);
        before = after;
    }
    LayoutClock {
        id: clock
        view: root.view
    }
    Timer {
        interval: 55
        repeat: true
        running: root.flipping
        onTriggered: root.turns = root.turns.map(turn => Math.max(0, turn - 1))
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: root.bg ? 10 : 0
        color: "#15100f"
        radius: 10
        border.color: "#26ffffff"

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6

            Item {
                id: board
                objectName: "flapBoard"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 60
                readonly property var grid: SceneDraw.flapGrid(width, height, root.columns, 5)

                CrispCanvas {
                    objectName: "flapText"
                    width: parent.width
                    height: parent.height - board.grid.height - board.grid.gapY
                    maxPixelScale: 2
                    readonly property var look: [root.key, root.times, root.turns, board.grid, root.canvasStops]
                    onLookChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        ctx.scale(pixelScale, pixelScale);
                        const rows = root.text.map((row, r) => row.map((char, c) => {
                                const turn = root.turns[r * root.columns + c] ?? 0;
                                return turn > 0 ? SceneDraw.FLAPS[(c * 7 + r * 11 + turn * 5) % SceneDraw.FLAPS.length] : char;
                            }));
                        SceneDraw.flaps(ctx, board.grid, rows.concat([root.times]), ["#fff2dc", "#fff2dc", root.canvasColorAt(0), root.canvasColorAt(0)]);
                    }
                }
                CrispCanvas {
                    objectName: "flapLevels"
                    width: parent.width
                    height: board.grid.height
                    anchors.bottom: parent.bottom
                    maxPixelScale: 1.5
                    // Five steps: the row repaints only when one of them flips.
                    readonly property string steps: SceneDraw.bands(root.bars, root.barRange, root.columns).map(level => Math.round(level * 5)).join("")
                    readonly property var look: [steps, board.grid, root.canvasStops]
                    onLookChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        ctx.scale(pixelScale, pixelScale);
                        SceneDraw.flapLevels(ctx, board.grid, Array.from(steps, step => Number(step) / 5), position => root.canvasColorAt(position));
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: root.view.hasPlayer
                spacing: 12
                LayoutProgress {
                    view: root.view
                    hideTimes: true
                    textColor: "#fff2dc"
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                }
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 0
                }
                LayoutDock {
                    view: root.view
                    controlColor: "#fff2dc"
                }
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 0
                }
            }
        }
    }
}
