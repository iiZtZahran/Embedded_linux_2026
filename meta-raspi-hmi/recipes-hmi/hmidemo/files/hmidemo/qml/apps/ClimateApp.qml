pragma ComponentBehavior: Bound
import QtQuick

AppPage {
    id: page

    title: qsTr("Climate")
    tools: Toggle {
        checked: Vehicle.climateOn
        Accessible.name: qsTr("Climate")
        onToggled: Vehicle.climateOn = checked
    }

    component Zone: Rectangle {
        id: zone

        required property bool driver
        readonly property real value: driver ? Vehicle.leftTemperature : Vehicle.rightTemperature
        readonly property int seat: driver ? Vehicle.leftSeat : Vehicle.rightSeat

        width: (page.width - 36 - 14) / 2
        height: 190
        radius: Theme.radius
        color: Theme.card

        Label {
            x: 16
            y: 12
            text: zone.driver ? qsTr("Driver") : qsTr("Passenger")
            color: Theme.textDim
            font.pixelSize: 13
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 42
            text: zone.value.toFixed(1) + "°"
            strong: true
            font.pixelSize: 46
        }
        IconButton {
            x: 10
            y: 50
            width: 48
            fill: Theme.panel
            symbol: "minus"
            text: qsTr("Colder")
            onClicked: Vehicle.setTemperature(zone.driver, zone.value - 0.5)
        }
        IconButton {
            anchors.right: parent.right
            anchors.rightMargin: 10
            y: 50
            width: 48
            fill: Theme.panel
            symbol: "plus"
            text: qsTr("Warmer")
            onClicked: Vehicle.setTemperature(zone.driver, zone.value + 0.5)
        }
        PushButton {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 128
            width: parent.width - 20
            height: 50
            fill: Theme.panel
            symbol: "armchair"
            tint: zone.seat > 0 ? Theme.warn : Theme.text
            text: zone.seat > 0 ? qsTr("Seat heating %1").arg(zone.seat) : qsTr("Seat heating off")
            onClicked: {
                const next = (zone.seat + 1) % 4;
                if (zone.driver)
                    Vehicle.leftSeat = next;
                else
                    Vehicle.rightSeat = next;
            }
        }
    }

    Column {
        anchors.fill: parent
        spacing: 12
        opacity: Vehicle.climateOn ? 1 : 0.45
        enabled: Vehicle.climateOn

        Row {
            spacing: 14
            Zone { driver: true }
            Zone { driver: false }
        }

        Row {
            spacing: 12
            Icon { anchors.verticalCenter: parent.verticalCenter; name: "fan"; size: 24 }
            LevelSlider {
                width: page.width - 36 - 24 - 12 - 12 - 24
                from: 1
                to: 7
                stepSize: 1
                snapMode: LevelSlider.SnapAlways
                value: Vehicle.fan
                Accessible.name: qsTr("Fan")
                onMoved: Vehicle.fan = value
            }
            Label {
                width: 24
                anchors.verticalCenter: parent.verticalCenter
                text: Vehicle.fan
                strong: true
                font.pixelSize: 17
            }
        }

        Row {
            spacing: 12

            component Option: PushButton {
                width: (page.width - 36 - 24) / 3
                height: 50
            }

            Option {
                symbol: "snowflake"
                text: qsTr("A/C")
                active: Vehicle.cooling
                onClicked: Vehicle.cooling = !Vehicle.cooling
            }
            Option {
                symbol: "wind"
                text: qsTr("Defrost")
                active: Vehicle.defrost
                onClicked: Vehicle.defrost = !Vehicle.defrost
            }
            Option {
                symbol: "refresh-cw"
                text: qsTr("Recirculate")
                active: Vehicle.recirculate
                onClicked: Vehicle.recirculate = !Vehicle.recirculate
            }
        }
    }
}
