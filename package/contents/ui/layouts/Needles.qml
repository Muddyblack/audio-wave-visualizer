pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../code/SceneDraw.js" as SceneDraw
import ".."

// Two backlit level meters, left and right, whose needles have weight.
Scene {
    id: root
    readonly property var targets: SceneDraw.channelLevels(view.visualizer.stereoSamples, bars, barRange)
    property var needles: [
        {
            position: 0,
            speed: 0
        },
        {
            position: 0,
            speed: 0
        }
    ]
    readonly property bool settled: needles.every((needle, i) => Math.abs(needle.position - targets[i]) < 0.002 && Math.abs(needle.speed) < 0.01)
    function rest() {
        needles = targets.map(target => ({
                    position: target,
                    speed: 0
                }));
    }
    onTargetsChanged: if (still)
        rest()
    onStillChanged: if (still)
        rest()
    Component.onCompleted: rest()
    // Needles keep swinging between audio frames and fall back after the last one.
    Timer {
        interval: Math.round(1000 / Math.max(15, Math.min(60, root.cfg.framerate ?? 30)))
        running: !root.still && !root.settled
        repeat: true
        property real last: 0
        onRunningChanged: last = Date.now()
        onTriggered: {
            const now = Date.now(), seconds = (now - last) / 1000;
            last = now;
            root.needles = root.needles.map((needle, i) => SceneDraw.swing({
                    position: needle.position,
                    speed: needle.speed
                }, root.targets[i], seconds));
        }
    }

    component Meter: Rectangle {
        id: meter
        property int channel: 0
        readonly property real unit: face.width / SceneDraw.METER.width
        readonly property real position: root.needles[channel].position
        color: "#1b1412"
        radius: 7
        CrispCanvas {
            id: face
            anchors.fill: parent
            anchors.margins: 3
            maxPixelScale: 3
            Component.onCompleted: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.scale(pixelScale * meter.unit, pixelScale * meter.unit);
                SceneDraw.meter(ctx, meter.channel ? "R" : "L");
            }
        }
        Rectangle {
            objectName: "meterLamp" + meter.channel
            x: face.x + 252 * meter.unit - width / 2
            y: face.y + 146 * meter.unit - height / 2
            width: 15 * meter.unit
            height: width
            radius: width / 2
            color: meter.position > SceneDraw.METER.red ? "#ff3b20" : "#7c1a12"
            border.color: "#40000000"
        }
        Item {
            anchors.fill: face
            clip: true
            Rectangle {
                objectName: "meterNeedle" + meter.channel
                width: Math.max(1, 2.6 * meter.unit)
                height: SceneDraw.METER.needle * meter.unit
                x: SceneDraw.METER.pivotX * meter.unit - width / 2
                y: SceneDraw.METER.pivotY * meter.unit - height
                color: "#140c0a"
                antialiasing: true
                transformOrigin: Item.Bottom
                rotation: SceneDraw.needleAngle(meter.position)
            }
            Rectangle {
                width: 76 * meter.unit
                height: width
                radius: width / 2
                x: SceneDraw.METER.pivotX * meter.unit - width / 2
                y: 148 * meter.unit
                color: "#241a17"
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.margin
        spacing: 8

        Item {
            id: stage
            objectName: "needlesStage"
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 40
            readonly property real meterWidth: Math.min((width - 10) / 2, height * SceneDraw.METER.width / SceneDraw.METER.height)
            Row {
                anchors.centerIn: parent
                spacing: 10
                Repeater {
                    model: 2
                    Meter {
                        required property int index
                        channel: index
                        width: stage.meterWidth
                        height: width * SceneDraw.METER.height / SceneDraw.METER.width
                    }
                }
            }
        }
        SceneFooter {
            view: root.view
        }
        LayoutProgress {
            view: root.view
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
        }
    }
}
