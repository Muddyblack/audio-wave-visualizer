import QtQuick
import "../../code/SceneDraw.js" as SceneDraw
import ".."
import "../text"

// A cassette with the track written on its label. The tape winds from the left
// reel to the right one as the song plays.
Scene {
    id: root
    readonly property string hand: script.status === FontLoader.Ready ? script.name : view.defaultFontFamily
    readonly property color ink: "#2a2350"
    readonly property var radii: SceneDraw.reels(clock.progress)
    property var angles: [0, 0]
    // The tape runs past the head at one speed, so a full reel turns slower.
    onAdvanced: seconds => angles = angles.map((angle, i) => (angle - seconds * 4200 / radii[i]) % 360)

    FontLoader {
        id: script
        source: "../../fonts/ReenieBeanie.ttf"
    }
    LayoutClock {
        id: clock
        view: root.view
    }

    Item {
        id: board
        objectName: "tapeBoard"
        readonly property real room: root.bg ? 24 : 0
        width: SceneDraw.TAPE.width
        height: SceneDraw.TAPE.height
        anchors.centerIn: parent
        scale: Math.min((root.width - room) / width, (root.height - room) / height)

        Rectangle {
            x: SceneDraw.TAPE.hole.x - 4
            y: SceneDraw.TAPE.hole.y - 4
            width: SceneDraw.TAPE.hole.width + 8
            height: SceneDraw.TAPE.hole.height + 8
            color: "#160c10"
            clip: true
            Repeater {
                model: 2
                Item {
                    id: reel
                    required property int index
                    readonly property real radius: root.radii[index]
                    x: (index ? SceneDraw.TAPE.right : SceneDraw.TAPE.left) - parent.x
                    y: SceneDraw.TAPE.hubY - parent.y
                    Rectangle {
                        objectName: "tapePack" + reel.index
                        width: reel.radius * 2
                        height: width
                        radius: width / 2
                        anchors.centerIn: parent
                        color: "#4a3028"
                        border.color: "#6b4a3c"
                        border.width: 1.5
                    }
                    CrispCanvas {
                        width: 36
                        height: 36
                        anchors.centerIn: parent
                        rotation: root.angles[reel.index]
                        maxPixelScale: 3
                        Component.onCompleted: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.reset();
                            ctx.scale(pixelScale, pixelScale);
                            SceneDraw.hub(ctx);
                        }
                    }
                }
            }
            Rectangle {
                width: 84
                height: 44
                radius: 4
                anchors.centerIn: parent
                color: "#cc160c10"
                border.color: "#33ffffff"
                LayoutWave {
                    view: root.view
                    anchors.fill: parent
                    anchors.margins: 4
                }
            }
        }
        CrispCanvas {
            objectName: "tapeShell"
            anchors.fill: parent
            maxPixelScale: 3
            readonly property color look: root.view.coverColor1
            onLookChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.scale(pixelScale, pixelScale);
                SceneDraw.cassette(ctx, root.view.coverColor1);
            }
        }
        CrispCanvas {
            objectName: "tapeStripe"
            y: 96
            width: parent.width
            height: 16
            maxPixelScale: 3
            readonly property color look: root.canvasColorAt(0)
            onLookChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.scale(pixelScale, pixelScale);
                ctx.translate(0, -y);
                SceneDraw.stripe(ctx, look);
            }
        }
        Text {
            objectName: "tapeTitle"
            x: 44
            y: 17
            width: 312
            height: 40
            verticalAlignment: Text.AlignBottom
            horizontalAlignment: root.cfg.textAlign === "center" ? Text.AlignHCenter : root.cfg.textAlign === "right" ? Text.AlignRight : Text.AlignLeft
            text: root.title
            textFormat: Text.PlainText
            color: root.ink
            font.family: root.hand
            font.pixelSize: Math.max(24, Math.min(44, 36 * (root.cfg.titleSize ?? 11) / 11))
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 24
            elide: Text.ElideRight
            renderType: Text.CurveRendering ?? Text.QtRendering
        }
        Text {
            objectName: "tapeArtist"
            x: 44
            y: 57
            width: 312
            height: 27
            verticalAlignment: Text.AlignBottom
            horizontalAlignment: root.cfg.textAlign === "center" ? Text.AlignHCenter : root.cfg.textAlign === "right" ? Text.AlignRight : Text.AlignLeft
            text: [root.artist, (root.cfg.showAlbum ?? false) ? root.view.album : "", root.source].filter(Boolean).join(" · ")
            textFormat: Text.PlainText
            color: root.ink
            opacity: 0.8
            font.family: root.hand
            font.pixelSize: 23
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 18
            elide: Text.ElideRight
            renderType: Text.CurveRendering ?? Text.QtRendering
        }
        LayoutProgress {
            view: root.view
            textColor: "#fff6e6"
            x: 44
            width: 312
            anchors.bottom: parent.top
            anchors.bottomMargin: -181
            height: implicitHeight
        }
        LayoutDock {
            view: root.view
            controlColor: "#2b1d19"
            anchors.horizontalCenter: parent.horizontalCenter
            y: 222 - height / 2
            width: implicitWidth
            height: implicitHeight
            scale: Math.min(1.25, 156 / Math.max(1, implicitWidth))
        }
    }
}
