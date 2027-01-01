import QtQuick

// Clock, outside temperature and connections, on top of the map.
Rectangle {
    id: bar

    signal settingsRequested(string section)

    width: row.width + 28
    height: 36
    radius: 18
    color: Theme.panel

    Row {
        id: row
        x: 14
        height: parent.height
        spacing: 10

        Label { height: parent.height; text: Store.time; strong: true; font.pixelSize: 15 }
        Label {
            height: parent.height
            visible: Weather.ready
            text: Math.round(Weather.temperature) + "°"
            color: Theme.textDim
        }
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            size: 17
            name: "satellite"
            color: Gps.fix ? Theme.good : Gps.receiver ? Theme.warn : Theme.textDim
        }
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: Network.available
            size: 17
            name: Network.connected ? (Network.wifiConnected ? "wifi" : "globe") : "wifi-off"
            color: Network.connected ? Theme.text : Theme.textDim
        }
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: Network.bluetoothPowered
            size: 17
            name: "bluetooth"
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mouse => bar.settingsRequested(mouse.x < width * 0.6 ? "gps" : "wifi")
    }
}
