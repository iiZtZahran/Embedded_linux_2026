pragma Singleton
import QtQuick
import QtCore

// Choices that survive a restart, the clock, and short messages.
QtObject {
    id: store

    property alias night: saved.night
    property alias miles: saved.miles
    property alias volume: saved.volume
    property alias headingUp: saved.headingUp
    property alias clockOffset: saved.clockOffset
    property alias latitude: saved.latitude
    property alias longitude: saved.longitude
    property alias bestScore: saved.bestScore
    readonly property var recents: JSON.parse(saved.recents)

    readonly property string speedUnit: miles ? "mph" : "km/h"
    readonly property string distanceUnit: miles ? "mi" : "km"

    property string time
    property string date

    property double timerEnd: 0 // ms since 1970, 0 when no timer runs
    property double now: Date.now()

    signal message(string text)

    function speed(kmh: real): int {
        return Math.round(miles ? kmh / 1.609344 : kmh);
    }

    function kilometres(km: real, digits: int): string {
        return (miles ? km / 1.609344 : km).toFixed(digits);
    }

    // Distance as spoken in directions: 80 m, 350 m, 2.4 km.
    function distance(metres: real): string {
        if (miles) {
            const mi = metres / 1609.344;
            return mi < 0.2 ? qsTr("%1 ft").arg(Math.round(metres * 3.28084 / 50) * 50)
                            : qsTr("%1 mi").arg(mi.toFixed(mi < 10 ? 1 : 0));
        }
        if (metres < 1000)
            return qsTr("%1 m").arg(Math.round(metres / 10) * 10);
        return qsTr("%1 km").arg((metres / 1000).toFixed(metres < 10000 ? 1 : 0));
    }

    function addRecent(name: string, latitude: real, longitude: real) {
        const list = recents.filter(place => place.name !== name);
        list.unshift({ name: name, latitude: latitude, longitude: longitude });
        saved.recents = JSON.stringify(list.slice(0, 6));
    }

    // The image has no time zone set, so the offset comes from the weather
    // service. Until then it is the system's own.
    function clockText(ms: double): string {
        const date = new Date(ms + clockOffset * 1000);
        return String(date.getUTCHours()).padStart(2, "0") + ":"
             + String(date.getUTCMinutes()).padStart(2, "0");
    }

    function updateClock() {
        now = Date.now();
        time = clockText(now);
        const day = new Date(now + clockOffset * 1000);
        date = Qt.formatDate(new Date(day.getUTCFullYear(), day.getUTCMonth(), day.getUTCDate()),
                             "ddd d MMM");
        if (timerEnd > 0 && now >= timerEnd) {
            timerEnd = 0;
            message(qsTr("The timer has finished"));
        }
    }

    onClockOffsetChanged: updateClock()

    property Settings _saved: Settings {
        id: saved

        property bool night: true
        property bool miles: false
        property real volume: 0.5
        property bool headingUp: false
        property int clockOffset: -new Date().getTimezoneOffset() * 60
        property real latitude: NaN
        property real longitude: NaN
        property int bestScore: 0
        property string recents: "[]"
    }

    property Timer _clock: Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: store.updateClock()
    }
}
