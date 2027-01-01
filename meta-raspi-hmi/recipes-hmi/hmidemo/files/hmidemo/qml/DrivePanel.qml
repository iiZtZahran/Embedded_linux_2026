pragma ComponentBehavior: Bound
import QtQuick

// What the driver needs all the time: gear, speed, range, and what plays.
Rectangle {
    id: panel

    signal appRequested(string name)

    color: Theme.panel
    radius: Theme.radius

    Row {
        x: 14
        y: 12
        spacing: 2

        Repeater {
            model: ["P", "R", "N", "D"]

            PushButton {
                required property string modelData
                width: 36
                height: 36
                implicitWidth: 36
                flat: true
                text: modelData
                active: Vehicle.gear === modelData
                font.pixelSize: 15
                Accessible.name: qsTr("Gear %1").arg(modelData)
                onClicked: Vehicle.setGear(modelData)
            }
        }
    }

    Column {
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: 12

        Row {
            anchors.right: parent.right
            spacing: 5
            Icon {
                name: Vehicle.charging ? "battery-charging" : "zap"
                size: 15
                anchors.verticalCenter: parent.verticalCenter
                color: percent.color
            }
            Label {
                id: percent
                text: Math.round(Vehicle.charge * 100) + "%"
                strong: true
                color: Vehicle.charge > 0.15 ? Theme.good : Theme.bad
            }
        }
        Label {
            anchors.right: parent.right
            text: Store.kilometres(Vehicle.range, 0) + " " + Store.distanceUnit
            color: Theme.textDim
            font.pixelSize: 12
        }
    }

    Item {
        id: speedRow
        y: 52
        width: parent.width
        height: 88

        component Arrow: Icon {
            required property int side
            anchors.verticalCenter: parent.verticalCenter
            size: 26
            color: Theme.good
            opacity: Vehicle.signalLit && (Vehicle.hazard || Vehicle.signal === side) ? 1 : 0.12
        }

        Arrow { side: -1; x: 20; name: "chevron-left" }
        Arrow { side: 1; x: parent.width - width - 20; name: "chevron-right" }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: -4
            text: Store.speed(Vehicle.speed)
            strong: true
            font.pixelSize: 62
            font.features: { "tnum": 1 }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 68
            text: Store.speedUnit + "  ·  "
                + (Vehicle.simulated ? qsTr("demo") : Gps.fix ? "GPS" : qsTr("no GPS signal"))
            color: Theme.textDim
            font.pixelSize: 12
        }
    }

    RoadView {
        anchors.top: speedRow.bottom
        anchors.topMargin: 6
        anchors.bottom: power.top
        anchors.bottomMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right

        MouseArea {
            anchors.fill: parent
            onClicked: panel.appRequested("car")
        }
    }

    // Power: to the right while driving, to the left while braking.
    Rectangle {
        id: power
        anchors.bottom: card.top
        anchors.bottomMargin: 10
        x: 16
        width: parent.width - 32
        height: 4
        radius: 2
        color: Theme.line

        Rectangle {
            readonly property real part: Vehicle.power >= 0
                                         ? Math.min(1, Vehicle.power / 100) * 0.7
                                         : Math.max(-1, Vehicle.power / 50) * 0.3
            x: parent.width * (0.3 + Math.min(0, part))
            width: parent.width * Math.abs(part)
            height: 4
            radius: 2
            color: part < 0 ? Theme.good : Theme.accent
        }
    }

    Rectangle {
        id: card
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        x: 10
        width: parent.width - 20
        height: 66
        radius: 12
        color: Theme.card

        // Music, once something was started.
        MouseArea {
            anchors.fill: parent
            visible: Player.track !== null
            onClicked: panel.appRequested("music")

            Column {
                x: 14
                width: parent.width - 14 - controls.width - 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Label { width: parent.width; text: Player.title; strong: true }
                Label {
                    width: parent.width
                    text: Player.artist
                    color: Theme.textDim
                    font.pixelSize: 12
                }
            }
            Row {
                id: controls
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                IconButton {
                    flat: true
                    symbol: Player.playing ? "pause" : "play"
                    text: Player.playing ? qsTr("Pause") : qsTr("Play")
                    onClicked: Player.toggle()
                }
                IconButton {
                    flat: true
                    symbol: "skip-forward"
                    text: qsTr("Next track")
                    onClicked: Player.next()
                }
            }
        }

        // Otherwise the trip.
        MouseArea {
            anchors.fill: parent
            visible: Player.track === null
            onClicked: panel.appRequested("energy")

            Row {
                anchors.fill: parent

                component Fact: Column {
                    required property string value
                    required property string caption
                    width: card.width / 3
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.value
                        strong: true
                        font.pixelSize: 16
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.caption
                        color: Theme.textDim
                        font.pixelSize: 11
                    }
                }

                Fact {
                    value: Store.kilometres(Vehicle.tripDistance, 1)
                    caption: qsTr("trip %1").arg(Store.distanceUnit)
                }
                Fact {
                    value: Math.round(Vehicle.tripTime / 60)
                    caption: qsTr("minutes")
                }
                Fact {
                    value: Vehicle.tripDistance > 0.2
                           ? Math.round(Vehicle.tripEnergy * 1000
                                        / (Vehicle.tripDistance / (Store.miles ? 1.609344 : 1)))
                           : "–"
                    caption: "Wh/" + Store.distanceUnit
                }
            }
        }
    }
}
