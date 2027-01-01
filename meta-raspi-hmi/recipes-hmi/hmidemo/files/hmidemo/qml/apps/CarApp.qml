pragma ComponentBehavior: Bound
import QtQuick

AppPage {
    id: page

    title: qsTr("Car")

    component Action: PushButton {
        width: 140
        height: 52
        symbolSize: 20
    }

    Column {
        id: leftColumn
        spacing: 10

        Action {
            symbol: Vehicle.locked ? "lock" : "lock-open"
            text: Vehicle.locked ? qsTr("Locked") : qsTr("Unlocked")
            active: Vehicle.locked
            onClicked: {
                if (!Vehicle.locked && Vehicle.anythingOpen)
                    Store.message(qsTr("Close the doors first"));
                else
                    Vehicle.locked = !Vehicle.locked;
            }
        }
        Action {
            symbol: "lightbulb"
            text: qsTr("Headlights")
            active: Vehicle.headlights
            onClicked: Vehicle.headlights = !Vehicle.headlights
        }
        Action {
            symbol: "triangle-alert"
            text: qsTr("Hazard")
            active: Vehicle.hazard
            fill: active ? Theme.bad : Theme.card
            onClicked: Vehicle.hazard = !Vehicle.hazard
        }
        Action {
            symbol: "battery-charging"
            text: Vehicle.charging ? qsTr("Charging") : qsTr("Charge")
            active: Vehicle.charging
            onClicked: Vehicle.toggleCharging()
        }
    }

    Item {
        id: top
        anchors.left: leftColumn.right
        anchors.right: rightColumn.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        Item {
            id: car
            anchors.centerIn: parent
            height: Math.min(parent.height, 420)
            width: height * 160 / 300

            readonly property real k: height / 300

            component Part: Image {
                anchors.fill: parent
                sourceSize: Qt.size(Math.round(width * Theme.scale), Math.round(height * Theme.scale))
            }
            component Door: Image {
                required property int index
                readonly property bool mirrored: index % 2 === 1
                visible: Vehicle.doors[index]
                source: "art/car-top-door.svg"
                mirror: mirrored
                x: (mirrored ? 128 : 32 - 44) * car.k
                y: (index < 2 ? 124 : 172) * car.k
                width: 44 * car.k
                height: 50 * car.k
                sourceSize: Qt.size(Math.round(width * Theme.scale), Math.round(height * Theme.scale))
            }
            component Spot: MouseArea {
                required property rect area
                x: area.x * car.k
                y: area.y * car.k
                width: area.width * car.k
                height: area.height * car.k
            }

            Part { source: "art/car-top-lights.svg"; visible: Vehicle.headlights }
            Door { index: 0 }
            Door { index: 1 }
            Door { index: 2 }
            Door { index: 3 }
            Part { source: "art/car-top.svg" }
            Part { source: "art/car-top-hood.svg"; visible: Vehicle.hoodOpen }
            Part { source: "art/car-top-trunk.svg"; visible: Vehicle.trunkOpen }

            Spot { area: Qt.rect(20, 10, 120, 95); onClicked: Vehicle.toggleHood() }
            Spot { area: Qt.rect(20, 235, 120, 60); onClicked: Vehicle.toggleTrunk() }
            Spot { area: Qt.rect(-10, 108, 90, 62); onClicked: Vehicle.toggleDoor(0) }
            Spot { area: Qt.rect(80, 108, 90, 62); onClicked: Vehicle.toggleDoor(1) }
            Spot { area: Qt.rect(-10, 171, 90, 62); onClicked: Vehicle.toggleDoor(2) }
            Spot { area: Qt.rect(80, 171, 90, 62); onClicked: Vehicle.toggleDoor(3) }
        }
    }

    Column {
        id: rightColumn
        anchors.right: parent.right
        spacing: 10

        Action {
            text: Vehicle.hoodOpen ? qsTr("Close hood") : qsTr("Open hood")
            active: Vehicle.hoodOpen
            onClicked: Vehicle.toggleHood()
        }
        Action {
            text: Vehicle.trunkOpen ? qsTr("Close trunk") : qsTr("Open trunk")
            active: Vehicle.trunkOpen
            onClicked: Vehicle.toggleTrunk()
        }
        Label {
            width: 140
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            color: Theme.textDim
            font.pixelSize: 12
            text: qsTr("Touch a door to open it")
        }
        Label {
            width: 140
            horizontalAlignment: Text.AlignHCenter
            text: qsTr("%1 %2").arg(Store.kilometres(Vehicle.odometer, 0)).arg(Store.distanceUnit)
            strong: true
            font.pixelSize: 16
        }
        Label {
            width: 140
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            color: Theme.textDim
            font.pixelSize: 12
            text: qsTr("Simulated, no car is connected")
        }
    }
}
