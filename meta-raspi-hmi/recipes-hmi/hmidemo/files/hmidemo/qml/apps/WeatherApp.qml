pragma ComponentBehavior: Bound
import QtQuick

AppPage {
    id: page

    title: qsTr("Weather")
    tools: IconButton {
        flat: true
        symbol: "refresh-cw"
        text: qsTr("Refresh")
        onClicked: Weather.refresh()
    }

    Column {
        anchors.centerIn: parent
        visible: !Weather.ready
        spacing: 12
        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "cloud-sun"; size: 56; color: Theme.textDim }
        Label {
            width: page.width - 80
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: Theme.textDim
            text: !Navigator.positionKnown
                  ? qsTr("The position is not known yet. Hold a finger on the map to set it.")
                  : Weather.failed ? qsTr("No weather data. Check the internet connection.")
                                   : qsTr("Loading…")
        }
    }

    Item {
        anchors.fill: parent
        visible: Weather.ready

        Icon { id: big; x: 20; y: 20; size: 110; name: Weather.icon(Weather.code, Weather.isDay); color: Theme.warn }
        Label {
            id: degrees
            anchors.left: big.right
            anchors.leftMargin: 28
            y: 14
            text: Math.round(Weather.temperature) + "°"
            strong: true
            font.pixelSize: 76
        }
        Label {
            anchors.left: degrees.left
            y: 108
            text: Weather.describe(Weather.code)
            font.pixelSize: 18
        }
        Column {
            anchors.right: parent.right
            y: 24
            spacing: 12
            component Detail: Row {
                required property string symbol
                required property string value
                spacing: 10
                Icon { name: parent.symbol; size: 20; color: Theme.textDim }
                Label { text: parent.value; font.pixelSize: 15 }
            }
            Detail { symbol: "thermometer"; value: qsTr("Feels like %1°").arg(Math.round(Weather.feelsLike)) }
            Detail { symbol: "droplets"; value: qsTr("%1% humidity").arg(Weather.humidity) }
            Detail { symbol: "wind"; value: Store.speed(Weather.wind) + " " + Store.speedUnit }
        }

        Row {
            id: week
            anchors.bottom: source.top
            anchors.bottomMargin: 8
            width: parent.width
            spacing: 10
            Repeater {
                model: Weather.days
                Rectangle {
                    id: dayCard
                    required property var modelData
                    width: (week.width - 40) / 5
                    height: 130
                    radius: Theme.radius
                    color: Theme.card
                    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 12; text: dayCard.modelData.day; color: Theme.textDim }
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 40; size: 34; name: Weather.icon(dayCard.modelData.code, true) }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 90
                        text: dayCard.modelData.high + "°  " + dayCard.modelData.low + "°"
                        strong: true
                    }
                }
            }
        }
        Label {
            id: source
            anchors.bottom: parent.bottom
            text: qsTr("Open-Meteo.com, updated %1").arg(Weather.updated)
            color: Theme.textDim
            font.pixelSize: 11
        }
    }
}
