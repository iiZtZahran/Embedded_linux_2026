pragma Singleton
import QtQuick

// Weather at the current position, from open-meteo.com. Needs no account.
QtObject {
    id: weather

    readonly property string host: SystemInfo.environment("HMI_WEATHER_URL",
                                                          "https://api.open-meteo.com/v1/forecast")
    property bool ready: false
    property bool failed: false
    property real temperature: 0
    property real feelsLike: 0
    property int humidity: 0
    property real wind: 0
    property int code: 0
    property bool isDay: true
    property var days: [] // {day, code, high, low}
    property string updated

    function describe(code: int): string {
        if (code === 0) return qsTr("Clear");
        if (code <= 2) return qsTr("Partly cloudy");
        if (code === 3) return qsTr("Cloudy");
        if (code <= 48) return qsTr("Fog");
        if (code <= 57) return qsTr("Drizzle");
        if (code <= 67) return qsTr("Rain");
        if (code <= 77) return qsTr("Snow");
        if (code <= 82) return qsTr("Showers");
        if (code <= 86) return qsTr("Snow showers");
        return qsTr("Thunderstorm");
    }

    function icon(code: int, day: bool): string {
        if (code === 0) return day ? "sun" : "moon";
        if (code <= 2) return day ? "cloud-sun" : "cloud";
        if (code === 3) return "cloud";
        if (code <= 48) return "cloud-fog";
        if (code <= 67) return "cloud-rain";
        if (code <= 77) return "cloud-snow";
        if (code <= 82) return "cloud-rain";
        if (code <= 86) return "cloud-snow";
        return "cloud-lightning";
    }

    function refresh() {
        if (!Navigator.positionKnown)
            return;
        // Two decimals are about 1 km, which is enough for the weather.
        const url = host + "?latitude=" + Navigator.position.latitude.toFixed(2)
                  + "&longitude=" + Navigator.position.longitude.toFixed(2)
                  + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,"
                  + "wind_speed_10m,weather_code,is_day"
                  + "&daily=weather_code,temperature_2m_max,temperature_2m_min"
                  + "&forecast_days=5&timezone=auto";
        const request = new XMLHttpRequest();
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            try {
                weather._use(JSON.parse(request.responseText));
                weather.failed = false;
            } catch (error) {
                console.warn("Weather:", request.status, error);
                weather.failed = true;
            }
        };
        request.open("GET", url);
        request.send();
    }

    function _use(data: var) {
        const current = data.current;
        temperature = current.temperature_2m;
        feelsLike = current.apparent_temperature;
        humidity = current.relative_humidity_2m;
        wind = current.wind_speed_10m;
        code = current.weather_code;
        isDay = current.is_day === 1;
        days = data.daily.time.map((time, i) => {
            const [year, month, day] = time.split("-").map(Number);
            return {
                day: i === 0 ? qsTr("Today") : Qt.formatDate(new Date(year, month - 1, day), "ddd"),
                code: data.daily.weather_code[i],
                high: Math.round(data.daily.temperature_2m_max[i]),
                low: Math.round(data.daily.temperature_2m_min[i])
            };
        });
        Store.clockOffset = data.utc_offset_seconds;
        updated = Store.clockText(Date.now());
        ready = true;
    }

    property Connections _position: Connections {
        target: Navigator
        function onPositionKnownChanged() { weather.refresh(); }
    }

    property Connections _network: Connections {
        target: Network
        function onConnectedChanged() {
            if (Network.connected)
                weather.refresh();
        }
    }

    property Timer _timer: Timer {
        // Soon again after a failure, for example before Wi-Fi is up.
        interval: weather.ready ? 30 * 60000 : 60000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: weather.refresh()
    }
}
