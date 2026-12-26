pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../code/SceneDraw.js" as SceneDraw
import ".."

// The spectrum as a city: every building is a frequency band that rises behind
// the street and lights its floors with the level.
Scene {
    id: root
    readonly property color wall: SceneDraw.mix(view.coverColor1, "#0c0b14", 0.8)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.margin
        spacing: 4

        SceneFooter {
            view: root.view
            texts.titleFactor: 1.6
        }

        Item {
            id: city
            objectName: "skylineCity"
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 30
            clip: true
            readonly property var plan: SceneDraw.buildings(width, height)
            readonly property var levels: SceneDraw.bands(root.bars, root.barRange, plan.length)

            Repeater {
                model: city.plan.length
                Item {
                    id: tower
                    required property int index
                    readonly property var plan: city.plan[index] ?? SceneDraw.buildings(24, 40)[0]
                    readonly property real level: city.levels[index] ?? 0
                    readonly property real windows: plan.floors * SceneDraw.FLOOR
                    readonly property color light: root.colorAt(city.plan.length > 1 ? index / (city.plan.length - 1) : 0)
                    x: plan.x
                    y: city.height - height + SceneDraw.sink(plan, level)
                    width: plan.width
                    height: plan.height + SceneDraw.ROOF

                    // The light shines through windows cut out of the walls, so
                    // a moving colour never repaints a canvas.
                    Rectangle {
                        x: 1
                        width: parent.width - 2
                        height: tower.windows
                        anchors.bottom: parent.bottom
                        color: tower.light
                    }
                    CrispCanvas {
                        id: walls
                        objectName: "towerWalls"
                        anchors.fill: parent
                        maxPixelScale: 2
                        readonly property var look: [tower.plan, root.wall]
                        onLookChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.reset();
                            ctx.scale(pixelScale, pixelScale);
                            SceneDraw.building(ctx, tower.plan, root.wall, null, false);
                        }
                    }
                    // The same building with its lights on, uncovered from the
                    // ground up; the canvas itself never repaints with the music.
                    Item {
                        objectName: "litFloors"
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: SceneDraw.litFloors(tower.plan, tower.level) * SceneDraw.FLOOR
                        clip: true
                        Rectangle {
                            x: 1
                            width: parent.width - 2
                            height: tower.windows
                            anchors.bottom: parent.bottom
                            color: tower.light
                        }
                        CrispCanvas {
                            objectName: "towerLights"
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            width: tower.width
                            height: tower.height
                            maxPixelScale: 2
                            readonly property var look: walls.look
                            onLookChanged: requestPaint()
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.reset();
                                ctx.scale(pixelScale, pixelScale);
                                SceneDraw.building(ctx, tower.plan, root.wall, null, true);
                            }
                        }
                    }
                }
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 2
                color: root.wall
            }
        }
        LayoutProgress {
            view: root.view
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
        }
    }
}
