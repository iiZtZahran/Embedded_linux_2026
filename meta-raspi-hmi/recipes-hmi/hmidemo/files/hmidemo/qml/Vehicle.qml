pragma Singleton
import QtQuick

// State of the car. There is no connection to a real car, so everything here
// is simulated, except that the speed comes from GPS when a receiver is
// connected.
// To use a real car, set these properties from CAN bus data instead.
QtObject {
    id: car

    readonly property bool simulated: !Gps.receiver

    property string gear: "P"
    property real speed: 0 // km/h
    property bool braking: false
    property real power: 0 // kW, negative while braking gives energy back

    readonly property real capacity: 60 // kWh
    property real charge: 0.78 // 0 to 1
    property bool charging: false
    readonly property real range: charge * capacity / averageUse * 1000 // km
    property real averageUse: 155 // Wh/km

    property real odometer: 12480 // km
    property real tripDistance: 0 // km
    property real tripEnergy: 0 // kWh
    property real tripTime: 0 // s
    property var history: [] // Wh/km for each quarter of a kilometre

    property int signal: 0 // -1 left, 1 right
    property bool hazard: false
    property bool signalLit: false

    property bool locked: false
    property bool headlights: true
    property bool hoodOpen: false
    property bool trunkOpen: false
    property var doors: [false, false, false, false] // front left, front right, rear left, rear right
    readonly property bool anythingOpen: hoodOpen || trunkOpen || doors.includes(true)

    property bool climateOn: true
    property bool cooling: true
    property bool defrost: false
    property bool recirculate: false
    property int fan: 3
    property real leftTemperature: 21
    property real rightTemperature: 21
    property int leftSeat: 0
    property int rightSeat: 0

    readonly property var _cruise: [50, 70, 50, 90, 110, 80, 40]
    property int _cruiseStep: 0
    property real _cruiseTime: 0
    property real _pieceDistance: 0
    property real _pieceEnergy: 0

    function setGear(next: string) {
        if (next === gear)
            return;
        if (next !== "P" && charging) {
            Store.message(qsTr("Unplug the charger first"));
            return;
        }
        if (next !== "P" && anythingOpen) {
            Store.message(qsTr("Close the doors first"));
            return;
        }
        if (speed > 5) {
            Store.message(qsTr("Stop the car first"));
            return;
        }
        gear = next;
        speed = 0;
    }

    function toggleDoor(index: int) {
        if (!_mayOpen())
            return;
        const next = doors.slice();
        next[index] = !next[index];
        doors = next;
    }

    function toggleHood() {
        if (_mayOpen())
            hoodOpen = !hoodOpen;
    }

    function toggleTrunk() {
        if (_mayOpen())
            trunkOpen = !trunkOpen;
    }

    function toggleCharging() {
        if (gear !== "P")
            Store.message(qsTr("Shift to P first"));
        else
            charging = !charging;
    }

    function setTemperature(left: bool, value: real) {
        const limited = Math.max(16, Math.min(28, value));
        if (left)
            leftTemperature = limited;
        else
            rightTemperature = limited;
    }

    function resetTrip() {
        tripDistance = 0;
        tripEnergy = 0;
        tripTime = 0;
        history = [];
    }

    // Brakes as hard as needed and shifts to P at the end of a route.
    function park() {
        gear = "P";
        speed = 0;
        braking = false;
    }

    function _mayOpen(): bool {
        if (gear !== "P")
            Store.message(qsTr("Shift to P first"));
        else if (locked)
            Store.message(qsTr("Unlock the car first"));
        else
            return true;
        return false;
    }

    function _targetSpeed(seconds: real): real {
        if (gear === "R")
            return 5;
        if (gear !== "D")
            return 0;
        if (Navigator.active)
            return Navigator.advisedSpeed;
        _cruiseTime += seconds;
        if (_cruiseTime > 15) {
            _cruiseTime = 0;
            _cruiseStep = (_cruiseStep + 1) % _cruise.length;
        }
        return _cruise[_cruiseStep];
    }

    function _step(seconds: real) {
        const before = speed;
        if (!simulated) {
            // GPS gives one value a second. Move there smoothly.
            const measured = Gps.fix ? Gps.speed * 3.6 : 0;
            speed += (measured - speed) * Math.min(1, 2 * seconds);
            if (speed < 0.5 && measured < 0.5)
                speed = 0;
            if (speed > 5 && gear === "P")
                gear = "D";
        } else {
            const target = _targetSpeed(seconds);
            speed = target > speed ? Math.min(target, speed + 9 * seconds)
                                   : Math.max(target, speed - 14 * seconds);
        }
        const change = (speed - before) / seconds; // km/h per second
        braking = gear === "P" || (simulated && change < -3);

        const km = speed / 3600 * seconds;
        if (simulated)
            Navigator.advance(km * 1000);

        // Rolling, air and inertia of a 1.8 t car, plus 0.5 kW for climate.
        const v = speed / 3.6;
        let kw = v * (180 + 0.36 * v * v + 1800 * change / 3.6) / 1000;
        kw = (kw > 0 ? kw / 0.9 : kw * 0.6) + (climateOn && gear !== "P" ? 0.5 : 0);
        // GPS speed can jump, which would look like impossible power.
        power = Math.max(-60, Math.min(150, kw));
        const kwh = power * seconds / 3600;
        charge = Math.max(0.01, Math.min(1, charge - kwh / capacity));

        if (gear === "P") {
            if (charging) {
                charge = Math.min(1, charge + 0.0004 * seconds);
                if (charge === 1)
                    charging = false;
            }
            return;
        }

        odometer += km;
        tripDistance += km;
        tripEnergy += kwh;
        tripTime += seconds;
        _pieceDistance += km;
        _pieceEnergy += kwh;
        if (_pieceDistance >= 0.25) {
            const use = _pieceEnergy * 1000 / _pieceDistance;
            history = history.concat(use).slice(-40);
            averageUse = Math.max(90, Math.min(300, averageUse * 0.97 + Math.min(use, 400) * 0.03));
            _pieceDistance = 0;
            _pieceEnergy = 0;
        }
    }

    // The demo must not drive on by itself when the receiver is unplugged.
    onSimulatedChanged: {
        if (simulated && gear !== "P")
            park();
    }

    property Timer _tick: Timer {
        interval: 100
        repeat: true
        running: true
        onTriggered: car._step(interval / 1000)
    }

    property Timer _blinker: Timer {
        interval: 400
        repeat: true
        running: car.signal !== 0 || car.hazard
        onTriggered: car.signalLit = !car.signalLit
        onRunningChanged: car.signalLit = running
    }
}
