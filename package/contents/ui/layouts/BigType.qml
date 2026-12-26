pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../code/SceneDraw.js" as SceneDraw
import ".."

// The title is the visualizer: each letter stretches with its own band.
Scene {
    id: root

    FontMetrics {
        id: metrics
        font.family: root.view.defaultFontFamily
        font.weight: Font.Black
        font.pixelSize: 100
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.margin
        spacing: 6

        Item {
            id: stage
            objectName: "bigTitle"
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 30
            readonly property var lines: SceneDraw.bigLines(root.title.toUpperCase(), width / Math.max(1, height)).map(line => SceneDraw.letters(line))
            readonly property int count: lines.reduce((sum, line) => sum + line.length, 0)
            readonly property var levels: SceneDraw.bands(root.bars, root.barRange, Math.max(1, count))
            readonly property real lineHeight: 0.84
            readonly property real size: {
                const widest = Math.max(1, ...lines.map(line => line.reduce((sum, letter) => sum + metrics.advanceWidth(letter), 0)));
                return Math.max(1, Math.floor(Math.min(width * 99 / widest, height / Math.max(1, lines.length) / lineHeight)));
            }
            Accessible.role: Accessible.StaticText
            Accessible.name: root.title

            TextEdge {
                target: words
                mode: root.view.textEdge
                edgeColor: root.view.textEdgeColor
            }
            Item {
                id: words
                width: stage.width
                height: stage.lines.length * stage.size * stage.lineHeight
                anchors.centerIn: parent
                Repeater {
                    model: stage.lines.length
                    Row {
                        id: line
                        required property int index
                        readonly property var letters: stage.lines[index] ?? []
                        readonly property int before: stage.lines.slice(0, index).reduce((sum, letters) => sum + letters.length, 0)
                        readonly property real foot: stage.size * stage.lineHeight * (index + 1) - stage.size * 0.05
                        x: root.cfg.textAlign === "left" ? 0 : root.cfg.textAlign === "right" ? stage.width - width : (stage.width - width) / 2
                        y: 0
                        Repeater {
                            model: line.letters.length
                            Text {
                                id: letter
                                required property int index
                                readonly property int place: line.before + index
                                objectName: "bigLetter"
                                y: line.foot - baselineOffset
                                text: line.letters[index] ?? ""
                                textFormat: Text.PlainText
                                color: root.colorAt(stage.count > 1 ? place / (stage.count - 1) : 0)
                                style: root.view.textStyle ?? Text.Normal
                                styleColor: root.view.textStyleColor ?? "#101318"
                                font.family: root.view.defaultFontFamily
                                font.weight: Font.Black
                                font.pixelSize: stage.size
                                renderType: Text.CurveRendering ?? Text.QtRendering
                                transform: Scale {
                                    origin.y: letter.baselineOffset
                                    yScale: SceneDraw.stretch(stage.levels[letter.place] ?? 0)
                                }
                            }
                        }
                    }
                }
            }
        }
        SceneFooter {
            view: root.view
            texts.titleShown: false
            texts.artistSize: 1.1
        }
        LayoutProgress {
            view: root.view
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
        }
    }
}
