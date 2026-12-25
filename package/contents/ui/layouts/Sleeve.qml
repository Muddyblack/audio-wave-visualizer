import QtQuick
import QtQuick.Layouts
import "../../code/SceneDraw.js" as SceneDraw
import ".."

// The cover as a record sleeve. Playing slides the record out and spins it;
// pausing puts it back.
Scene {
    id: root
    property real angle: 0
    onAdvanced: seconds => angle = (angle + seconds * 200) % 360

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.margin
        spacing: 8

        Item {
            id: stage
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 60
            readonly property real reach: 0.46
            readonly property real coverWidth: art.visible ? art.implicitWidth : 0
            readonly property real shift: art.visible ? out * record.width * reach : 0
            property real out: root.view.isPlaying ? 1 : 0
            Behavior on out {
                enabled: !root.still
                NumberAnimation {
                    duration: 900
                    easing.type: Easing.OutCubic
                }
            }

            Item {
                id: record
                objectName: "sleeveRecord"
                width: Math.round((art.visible ? art.artSize : Math.min(stage.width, stage.height)) * 0.95)
                height: width
                anchors.verticalCenter: parent.verticalCenter
                // Behind the sleeve, its far edge travels past the opening.
                x: art.visible ? art.x + (stage.coverWidth - width) * (1 - 0.5 * (1 - stage.out)) + stage.shift : (stage.width - width) / 2

                CrispCanvas {
                    anchors.fill: parent
                    maxPixelScale: 3
                    Component.onCompleted: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        ctx.scale(pixelScale, pixelScale);
                        SceneDraw.record(ctx, width);
                    }
                }
                Rectangle {
                    anchors.fill: label
                    radius: width / 2
                    color: root.colorAt(0)
                }
                CrispCanvas {
                    id: label
                    objectName: "recordLabel"
                    anchors.centerIn: parent
                    width: Math.round(parent.width * 0.36)
                    height: width
                    rotation: root.angle
                    maxPixelScale: 3
                    readonly property color look: root.view.coverColor1
                    onLookChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        ctx.scale(pixelScale, pixelScale);
                        SceneDraw.label(ctx, width, null, root.view.coverColor1);
                    }
                }
            }
            LayoutArt {
                id: art
                view: root.view
                size: Math.min(stage.height, stage.width / (ratio + stage.reach)) * Math.min(1, (root.cfg.artScale ?? 100) / 100)
                ringShrink: 8
                anchors.verticalCenter: parent.verticalCenter
                x: Math.round((stage.width - stage.coverWidth - stage.shift) / 2)
                width: implicitWidth
                height: implicitHeight
            }
        }
        SceneFooter {
            view: root.view
        }
        LayoutProgress {
            view: root.view
            artShown: art.visible
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
        }
    }
}
