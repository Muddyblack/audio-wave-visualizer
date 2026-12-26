import QtQuick

// Sample tracks for the settings previews; no connection to real playback.
QtObject {
    // The browser studio plays the same three albums.
    readonly property var tracks: [
        {
            track: "A Little Further",
            artist: "Northbound",
            album: "Open Horizons",
            cover: "covers/open-horizons.svg"
        },
        {
            track: "Neon Hours",
            artist: "Velvet Static",
            album: "Afterglow City",
            cover: "covers/afterglow-city.svg"
        },
        {
            track: "After the Rain",
            artist: "Lumen Coast",
            album: "Tidewater",
            cover: "covers/tidewater.svg"
        }
    ]
    property int trackIndex: 0
    readonly property string sampleTrack: tracks[trackIndex].track
    readonly property string sampleArtist: tracks[trackIndex].artist
    property string track: sampleTrack
    property string artist: sampleArtist
    property string album: tracks[trackIndex].album
    property string identity: "Music"
    property string artUrl: Qt.resolvedUrl(tracks[trackIndex].cover).toString()
    property string desktopEntry: ""
    property real length: 238
    property real position: 91
    property real volume: 0.6
    property bool canSeek: false
    property bool shuffle: false
    property int loopState: 0
    property var metadata: ({
            "xesam:genre": ["Ambient"],
            "xesam:trackNumber": 4 + trackIndex,
            "xesam:contentCreated": "2024"
        })
    function previous() {
        trackIndex = (trackIndex + tracks.length - 1) % tracks.length;
        position = 0;
    }
    function next() {
        trackIndex = (trackIndex + 1) % tracks.length;
        position = 0;
    }
    function togglePlaying() {
    }
}
