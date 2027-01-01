import QtQuick

// The car seen from behind on a road that moves with the speed.
Item {
    id: view

    property real offset: 0
    readonly property bool moving: Vehicle.speed > 0.5

    clip: true

    // A Timer and not an animation: 30 frames a second are enough here, and
    // leave time for the map on a small board.
    Timer {
        interval: 33
        repeat: true
        running: view.moving && view.visible
        onTriggered: {
            const direction = Vehicle.gear === "R" ? -1 : 1;
            view.offset = (view.offset + direction * Vehicle.speed * 0.09 + 120) % 120;
        }
    }

    Item {
        id: road

        width: 250
        height: 700
        x: (view.width - width) / 2
        y: view.height - height
        transform: Rotation {
            origin.x: road.width / 2
            origin.y: road.height
            axis { x: 1; y: 0; z: 0 }
            angle: 66
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.night ? "#1f242c" : "#d3d9e0"
        }
        // Lane that the car will take
        Rectangle {
            x: 73
            width: 104
            height: parent.height
            visible: Vehicle.gear !== "P"
            opacity: Navigator.active ? 0.5 : 0.16
            gradient: Gradient {
                GradientStop { position: 0.2; color: "transparent" }
                GradientStop { position: 0.9; color: Theme.accent }
            }
        }
        Repeater {
            model: [0, 246]
            Rectangle {
                required property int modelData
                x: modelData
                width: 4
                height: parent.height
                color: Theme.night ? "#7d8796" : "#ffffff"
            }
        }
        Repeater {
            model: 14
            Rectangle {
                required property int index
                x: index % 2 ? 62 : 184
                y: Math.floor(index / 2) * 120 - 120 + view.offset
                width: 4
                height: 56
                color: Theme.night ? "#7d8796" : "#ffffff"
            }
        }
    }

    // The far end of the road fades away.
    Rectangle {
        width: parent.width
        height: parent.height * 0.62
        gradient: Gradient {
            GradientStop { position: 0.25; color: Theme.panel }
            GradientStop { position: 1; color: Qt.alpha(Theme.panel, 0) }
        }
    }

    component Layer: Image {
        anchors.fill: car
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(car.width * Theme.scale, car.height * Theme.scale)
    }

    Image {
        id: car
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        width: 150
        height: 120
        sourceSize: Qt.size(width * Theme.scale, height * Theme.scale)
        source: "art/car-rear.svg"
    }
    Layer { source: "art/car-rear-brake.svg"; visible: Vehicle.braking }
    Layer {
        source: "art/car-rear-left.svg"
        visible: Vehicle.signalLit && (Vehicle.hazard || Vehicle.signal < 0)
    }
    Layer {
        source: "art/car-rear-right.svg"
        visible: Vehicle.signalLit && (Vehicle.hazard || Vehicle.signal > 0)
    }
}
