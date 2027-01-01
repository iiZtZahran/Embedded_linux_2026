pragma ComponentBehavior: Bound
import QtQuick

// Bottom bar: climate, apps and volume, always in reach.
Item {
    id: dock

    required property string currentApp
    signal appRequested(string name)
    signal homeRequested()

    component Temperature: Row {
        id: temperature
        required property bool driver
        readonly property real value: driver ? Vehicle.leftTemperature : Vehicle.rightTemperature
        anchors.verticalCenter: parent.verticalCenter

        IconButton {
            width: 36
            flat: true
            symbol: "chevron-left"
            symbolSize: 18
            text: qsTr("Colder")
            onClicked: Vehicle.setTemperature(temperature.driver, temperature.value - 0.5)
        }
        PushButton {
            width: 54
            flat: true
            text: temperature.value.toFixed(1) + "°"
            font.pixelSize: 17
            tint: Vehicle.climateOn ? Theme.text : Theme.textDim
            onClicked: dock.appRequested("climate")
        }
        IconButton {
            width: 36
            flat: true
            symbol: "chevron-right"
            symbolSize: 18
            text: qsTr("Warmer")
            onClicked: Vehicle.setTemperature(temperature.driver, temperature.value + 0.5)
        }
    }

    Temperature { driver: true; x: 8 }

    Row {
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: [
                { name: "", symbol: "map", text: qsTr("Map") },
                { name: "car", symbol: "car", text: qsTr("Car") },
                { name: "music", symbol: "music", text: qsTr("Music") },
                { name: "apps", symbol: "layout-grid", text: qsTr("All apps") },
                { name: "weather", symbol: "cloud-sun", text: qsTr("Weather") },
                { name: "settings", symbol: "settings", text: qsTr("Settings") }
            ]

            IconButton {
                required property var modelData
                width: 52
                height: 48
                flat: true
                symbol: modelData.symbol
                symbolSize: 24
                text: modelData.text
                active: dock.currentApp === modelData.name
                onClicked: {
                    if (modelData.name === "" || active)
                        dock.homeRequested();
                    else
                        dock.appRequested(modelData.name);
                }
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter

        IconButton {
            flat: true
            symbol: Player.muted || Store.volume === 0 ? "volume-x" : "volume-2"
            text: qsTr("Mute")
            onClicked: Player.muted = !Player.muted
        }
        LevelSlider {
            width: 84
            anchors.verticalCenter: parent.verticalCenter
            value: Store.volume
            Accessible.name: qsTr("Volume")
            onMoved: Player.setVolume(value)
        }
    }
}
