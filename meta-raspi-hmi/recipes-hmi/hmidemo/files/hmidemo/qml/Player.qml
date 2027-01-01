pragma Singleton
import QtQuick
import QtMultimedia

// Plays the tracks of the music library one after the other.
QtObject {
    id: player

    readonly property var tracks: MusicLibrary.tracks
    property int index: -1
    readonly property var track: index >= 0 && index < tracks.length ? tracks[index] : null
    readonly property bool playing: media.playbackState === MediaPlayer.PlayingState
    readonly property string title: {
        if (!track)
            return "";
        return media.metaData.stringValue(MediaMetaData.Title) || track.title;
    }
    readonly property string artist: {
        if (!track)
            return "";
        return media.metaData.stringValue(MediaMetaData.ContributingArtist)
            || media.metaData.stringValue(MediaMetaData.AlbumArtist) || track.folder;
    }
    readonly property real position: media.position
    readonly property real duration: media.duration
    property bool shuffle: false
    property bool muted: false
    property int _failures: 0

    function play(track: int) {
        if (track < 0 || track >= tracks.length)
            return;
        index = track;
        media.source = tracks[track].url;
        media.play();
    }

    function toggle() {
        if (playing)
            media.pause();
        else if (track)
            media.play();
        else
            play(0);
    }

    function next() {
        if (tracks.length === 0)
            return;
        if (shuffle && tracks.length > 1) {
            const step = 1 + Math.floor(Math.random() * (tracks.length - 1));
            play((index + step) % tracks.length);
        } else {
            play((index + 1) % tracks.length);
        }
    }

    function previous() {
        if (tracks.length === 0)
            return;
        if (media.position > 3000)
            media.position = 0;
        else
            play((index - 1 + tracks.length) % tracks.length);
    }

    function seek(position: real) {
        media.position = position;
    }

    function setVolume(volume: real) {
        muted = false;
        Store.volume = Math.max(0, Math.min(1, volume));
    }

    // Keep the current track when the list changes, or stop if it is gone.
    onTracksChanged: {
        if (media.source.toString() === "")
            return;
        index = tracks.findIndex(item => item.url.toString() === media.source.toString());
        if (index < 0) {
            media.stop();
            media.source = "";
        }
    }

    Component.onCompleted: MusicLibrary.scan()

    property MediaPlayer _media: MediaPlayer {
        id: media

        audioOutput: AudioOutput {
            muted: player.muted
            // What the ear hears as half is much less than half the signal.
            volume: Store.volume * Store.volume
        }
        onPlaybackStateChanged: {
            if (playbackState === MediaPlayer.PlayingState)
                player._failures = 0;
        }
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.EndOfMedia)
                Qt.callLater(player.next);
        }
        onErrorOccurred: (error, text) => {
            console.warn("Music:", text);
            Store.message(qsTr("Could not play %1").arg(player.track ? player.track.title : ""));
            // Skip a broken file, but do not run through the list forever.
            if (player.track && ++player._failures < 3)
                Qt.callLater(player.next);
        }
    }
}
