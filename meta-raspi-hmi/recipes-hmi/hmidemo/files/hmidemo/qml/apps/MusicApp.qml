pragma ComponentBehavior: Bound
import QtQuick

AppPage {
    id: page

    function clock(ms: real): string {
        const seconds = Math.floor(ms / 1000);
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0");
    }

    title: qsTr("Music")
    tools: IconButton {
        flat: true
        enabled: !MusicLibrary.scanning
        symbol: "refresh-cw"
        text: qsTr("Look for music again")
        onClicked: MusicLibrary.scan()
    }

    Component.onCompleted: MusicLibrary.scan()

    Column {
        anchors.centerIn: parent
        visible: Player.tracks.length === 0
        spacing: 12
        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "disc-3"; size: 56; color: Theme.textDim }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: MusicLibrary.scanning ? qsTr("Looking for music…") : qsTr("No music found")
            strong: true
            font.pixelSize: 17
        }
        Label {
            width: page.width - 80
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("Plug in a USB drive with MP3, FLAC, OGG or WAV files, then touch the refresh button.")
            color: Theme.textDim
        }
    }

    ListView {
        id: list
        anchors.top: parent.top
        anchors.bottom: now.top
        anchors.bottomMargin: 8
        width: parent.width
        clip: true
        model: Player.tracks
        currentIndex: Player.index
        delegate: MouseArea {
            id: row
            required property int index
            required property var modelData
            readonly property bool current: index === Player.index
            width: ListView.view.width
            height: 50
            onClicked: Player.play(index)

            Rectangle {
                anchors.fill: parent
                radius: 10
                color: row.pressed ? Theme.cardPressed : row.current ? Theme.card : "transparent"
            }
            Icon {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                size: 20
                name: row.current ? "volume-2" : "music"
                color: row.current ? Theme.accent : Theme.textDim
            }
            Column {
                x: 46
                width: parent.width - 60
                anchors.verticalCenter: parent.verticalCenter
                Label {
                    width: parent.width
                    text: row.modelData.title
                    strong: true
                    color: row.current ? Theme.accent : Theme.text
                }
                Label { width: parent.width; text: row.modelData.folder; color: Theme.textDim; font.pixelSize: 12 }
            }
        }
    }

    Rectangle {
        id: now
        anchors.bottom: parent.bottom
        width: parent.width
        height: 118
        radius: Theme.radius
        color: Theme.card
        visible: Player.tracks.length > 0

        Column {
            x: 16
            y: 12
            width: parent.width - transport.width - 36
            Label {
                width: parent.width
                text: Player.track ? Player.title : qsTr("Choose a track")
                strong: true
                font.pixelSize: 17
            }
            Label { width: parent.width; text: Player.artist; color: Theme.textDim; font.pixelSize: 13 }
        }
        Row {
            id: transport
            anchors.right: parent.right
            anchors.rightMargin: 10
            y: 10
            spacing: 2
            IconButton {
                flat: true
                symbol: "shuffle"
                text: qsTr("Shuffle")
                tint: Player.shuffle ? Theme.accent : Theme.textDim
                onClicked: Player.shuffle = !Player.shuffle
            }
            IconButton { flat: true; symbol: "skip-back"; text: qsTr("Previous track"); onClicked: Player.previous() }
            IconButton {
                width: 50
                active: true
                symbol: Player.playing ? "pause" : "play"
                text: Player.playing ? qsTr("Pause") : qsTr("Play")
                onClicked: Player.toggle()
            }
            IconButton { flat: true; symbol: "skip-forward"; text: qsTr("Next track"); onClicked: Player.next() }
        }
        Label {
            id: elapsed
            x: 16
            y: 74
            width: 40
            height: 36
            text: page.clock(Player.position)
            color: Theme.textDim
            font.pixelSize: 12
        }
        LevelSlider {
            anchors.left: elapsed.right
            anchors.right: total.left
            y: 74
            to: Math.max(1, Player.duration)
            value: Player.position
            enabled: Player.duration > 0
            Accessible.name: qsTr("Position")
            onMoved: Player.seek(value)
        }
        Label {
            id: total
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 74
            width: 46
            height: 36
            horizontalAlignment: Text.AlignRight
            text: page.clock(Player.duration)
            color: Theme.textDim
            font.pixelSize: 12
        }
    }
}
