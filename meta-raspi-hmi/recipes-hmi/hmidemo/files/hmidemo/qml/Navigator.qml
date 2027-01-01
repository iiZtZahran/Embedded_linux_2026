pragma Singleton
import QtQuick
import QtPositioning
import QtLocation

// Position, search and route guidance.
QtObject {
    id: nav

    enum State { Idle, Loading, Preview, Active }

    readonly property string userAgent: "raspi-hmi/" + Qt.application.version

    property var position: QtPositioning.coordinate(51.5007, -0.1246)
    // False until GPS, a saved position or the person gives a position.
    property bool positionKnown: false
    property real heading: 0

    property int state: Navigator.Idle
    readonly property bool active: state === Navigator.Active
    property var destination: QtPositioning.coordinate()
    property string destinationName

    property var path: []
    property real length: 0 // m
    property real duration: 0 // s
    property real travelled: 0 // m
    property var maneuvers: [] // {at, text, icon}, sorted by distance from the start
    property int nextManeuver: 0
    readonly property real remaining: Math.max(0, length - travelled)
    readonly property real remainingTime: length > 0 ? duration * remaining / length : 0
    readonly property real maneuverDistance: nextManeuver < maneuvers.length
                                             ? maneuvers[nextManeuver].at - travelled : remaining
    readonly property string instruction: nextManeuver < maneuvers.length
                                          ? maneuvers[nextManeuver].text
                                          : qsTr("Arrive at %1").arg(destinationName)
    readonly property string instructionIcon: nextManeuver < maneuvers.length
                                              ? maneuvers[nextManeuver].icon : "flag"

    // Speed for the simulated car: slow before turns, stop at the end.
    readonly property real advisedSpeed: {
        const average = duration > 0 ? length / duration * 3.6 : 50;
        const cruise = Math.max(30, Math.min(130, average * 1.15));
        const turn = Math.max(25, Math.sqrt(2 * 2 * Math.max(0, maneuverDistance - 15)) * 3.6);
        const stop = Math.max(4, Math.sqrt(2 * 2 * remaining) * 3.6);
        return Math.min(cruise, turn, stop);
    }

    property alias searching: geocoder.searching
    property var results: [] // {name, detail, coordinate}
    property string searchMessage

    property var _distances: [] // Distance from the start for each point of the path
    property int _piece: 0
    property int _offRoute: 0
    property double _lastReroute: 0

    function setPosition(coordinate: var) {
        position = coordinate;
        positionKnown = true;
        _save();
    }

    function search(text: string) {
        text = text.trim();
        if (text === "")
            return;
        results = [];
        searchMessage = "";
        geocoder.query = text;
        geocoder.update();
    }

    function clearSearch() {
        geocoder.reset();
        results = [];
        searchMessage = "";
    }

    function routeTo(coordinate: var, name: string) {
        if (!positionKnown) {
            Store.message(qsTr("Hold a finger on the map to set where you are"));
            return;
        }
        stop();
        destination = coordinate;
        destinationName = name;
        _calculate();
    }

    function start() {
        if (state !== Navigator.Preview)
            return;
        state = Navigator.Active;
        Store.addRecent(destinationName, destination.latitude, destination.longitude);
        if (Vehicle.simulated)
            Vehicle.setGear("D");
    }

    function stop() {
        routes.reset();
        state = Navigator.Idle;
        Vehicle.signal = 0;
        path = [];
        maneuvers = [];
        _distances = [];
        length = 0;
        duration = 0;
        travelled = 0;
    }

    // Moves the simulated car along the route.
    function advance(metres: real) {
        if (!active || metres <= 0)
            return;
        travelled = Math.min(length, travelled + metres);
        while (_piece < path.length - 2 && _distances[_piece + 1] < travelled)
            ++_piece;
        const from = path[_piece];
        const to = path[_piece + 1];
        const pieceLength = _distances[_piece + 1] - _distances[_piece];
        const part = pieceLength > 0 ? (travelled - _distances[_piece]) / pieceLength : 1;
        position = QtPositioning.coordinate(from.latitude + (to.latitude - from.latitude) * part,
                                            from.longitude + (to.longitude - from.longitude) * part);
        if (pieceLength > 1)
            _turnTowards(from.azimuthTo(to));
        _progress();
    }

    function _turnTowards(target: real) {
        const difference = ((target - heading + 540) % 360) - 180;
        heading = (heading + difference * 0.35 + 360) % 360;
    }

    function _progress() {
        while (nextManeuver < maneuvers.length && maneuvers[nextManeuver].at <= travelled)
            ++nextManeuver;

        const near = maneuverDistance < 90 && nextManeuver < maneuvers.length;
        const icon = near ? maneuvers[nextManeuver].icon : "";
        Vehicle.signal = icon.includes("left") ? -1 : icon.includes("right") ? 1 : 0;

        if (remaining < 8 || (!Vehicle.simulated && remaining < 30)) {
            const name = destinationName;
            stop();
            if (Vehicle.simulated)
                Vehicle.park();
            _save();
            Store.message(qsTr("You have arrived at %1").arg(name));
        }
    }

    function _calculate() {
        state = Navigator.Loading;
        query.clearWaypoints();
        query.addWaypoint(position);
        query.addWaypoint(destination);
        routes.update();
    }

    function _icon(direction: int): string {
        switch (direction) {
        case RouteManeuver.DirectionBearRight:
        case RouteManeuver.DirectionLightRight: return "arrow-up-right";
        case RouteManeuver.DirectionRight:
        case RouteManeuver.DirectionHardRight: return "corner-up-right";
        case RouteManeuver.DirectionUTurnRight:
        case RouteManeuver.DirectionUTurnLeft: return "undo-2";
        case RouteManeuver.DirectionHardLeft:
        case RouteManeuver.DirectionLeft: return "corner-up-left";
        case RouteManeuver.DirectionLightLeft:
        case RouteManeuver.DirectionBearLeft: return "arrow-up-left";
        default: return "arrow-up";
        }
    }

    function _useRoute(route: var, wasActive: bool) {
        const points = route.path;
        const distances = [0];
        for (let i = 1; i < points.length; ++i)
            distances.push(distances[i - 1] + points[i - 1].distanceTo(points[i]));
        const total = distances[distances.length - 1];
        if (points.length < 2 || total < 1) {
            Store.message(qsTr("You are already there"));
            stop();
            return;
        }

        // The service rounds its distances, so fit them to the path.
        const fit = route.distance > 0 ? total / route.distance : 1;
        const list = [];
        let at = 0;
        for (const segment of route.segments) {
            const maneuver = segment.maneuver;
            // The first one is the departure, the last one the arrival.
            if (at > 0 && segment.distance > 0 && maneuver.valid) {
                list.push({
                    at: at * fit,
                    text: maneuver.instructionText,
                    icon: _icon(maneuver.direction)
                });
            }
            at += segment.distance;
        }

        _distances = distances;
        _piece = 0;
        _offRoute = 0;
        travelled = 0;
        nextManeuver = 0;
        maneuvers = list;
        length = total;
        duration = route.travelTime;
        path = points;
        state = wasActive ? Navigator.Active : Navigator.Preview;
    }

    // Finds the place on the route that is closest to the GPS position.
    function _followGps() {
        let best = Infinity;
        let bestTravelled = travelled;
        let bestPiece = _piece;
        const scaleX = Math.cos(position.latitude * Math.PI / 180) * 111320;
        const scaleY = 110540;
        // Look only ahead of the last place, so that a road that is used twice
        // does not make the guidance jump.
        for (let i = _piece; i < path.length - 1 && _distances[i] - travelled < 1500; ++i) {
            const ax = (path[i].longitude - position.longitude) * scaleX;
            const ay = (path[i].latitude - position.latitude) * scaleY;
            const bx = (path[i + 1].longitude - position.longitude) * scaleX;
            const by = (path[i + 1].latitude - position.latitude) * scaleY;
            const dx = bx - ax;
            const dy = by - ay;
            const squared = dx * dx + dy * dy;
            const part = squared > 0 ? Math.max(0, Math.min(1, -(ax * dx + ay * dy) / squared)) : 0;
            const offset = Math.hypot(ax + part * dx, ay + part * dy);
            if (offset < best) {
                best = offset;
                bestPiece = i;
                bestTravelled = _distances[i] + part * (_distances[i + 1] - _distances[i]);
            }
        }

        if (best < 50) {
            _offRoute = 0;
            _piece = bestPiece;
            travelled = Math.max(travelled, bestTravelled);
            _progress();
        } else if (++_offRoute >= 5 && Date.now() - _lastReroute > 20000) {
            _lastReroute = Date.now();
            _offRoute = 0;
            Store.message(qsTr("Finding a new route"));
            routes.rerouting = true;
            _calculate();
        }
    }

    function _save() {
        if (positionKnown) {
            Store.latitude = position.latitude;
            Store.longitude = position.longitude;
        }
    }

    Component.onCompleted: {
        if (!isNaN(Store.latitude) && !isNaN(Store.longitude))
            setPosition(QtPositioning.coordinate(Store.latitude, Store.longitude));
    }

    property Connections _gps: Connections {
        target: Gps

        function onPositionUpdated() {
            nav.position = QtPositioning.coordinate(Gps.latitude, Gps.longitude);
            nav.positionKnown = true;
            nav.heading = Gps.heading;
            if (nav.active)
                nav._followGps();
        }
    }

    property Timer _saver: Timer {
        interval: 60000
        repeat: true
        running: Gps.fix || nav.active
        onTriggered: nav._save()
    }

    // Free OpenStreetMap services. The variables select other servers.
    property Plugin plugin: Plugin {
        name: "osm"
        locales: ["en_US"]

        PluginParameter {
            name: "osm.useragent"
            value: nav.userAgent
        }
        PluginParameter {
            name: "osm.mapping.providersrepository.disabled"
            value: true
        }
        PluginParameter {
            name: "osm.mapping.custom.host"
            value: SystemInfo.environment("HMI_TILE_URL", "https://tile.openstreetmap.org/")
        }
        PluginParameter {
            name: "osm.mapping.custom.mapcopyright"
            value: "OpenStreetMap"
        }
        PluginParameter {
            name: "osm.mapping.custom.datacopyright"
            value: "OpenStreetMap contributors"
        }
        PluginParameter {
            // 200 MB, so that places seen before also work without internet.
            name: "osm.mapping.cache.disk.size"
            value: 200 * 1024 * 1024
        }
        PluginParameter {
            name: "osm.routing.host"
            value: SystemInfo.environment("HMI_ROUTING_URL",
                                          "https://router.project-osrm.org/route/v1/driving/")
        }
        PluginParameter {
            name: "osm.geocoding.host"
            value: SystemInfo.environment("HMI_GEOCODING_URL",
                                          "https://nominatim.openstreetmap.org")
        }
    }

    property RouteModel _routes: RouteModel {
        id: routes

        property bool rerouting: false

        plugin: nav.plugin
        autoUpdate: false
        query: RouteQuery {
            id: query
            travelModes: RouteQuery.CarTravel
        }
        onStatusChanged: {
            if (nav.state !== Navigator.Loading)
                return;
            if (status === RouteModel.Ready && count > 0) {
                nav._useRoute(get(0), rerouting);
                rerouting = false;
            } else if (status === RouteModel.Error || status === RouteModel.Ready) {
                rerouting = false;
                console.warn("Route:", errorString);
                nav.stop();
                Store.message(qsTr("No route found. Check the internet connection."));
            }
        }
    }

    property GeocodeModel _geocoder: GeocodeModel {
        id: geocoder

        readonly property bool searching: status === GeocodeModel.Loading

        plugin: nav.plugin
        autoUpdate: false
        limit: 6
        onLocationsChanged: {
            const list = [];
            for (let i = 0; i < count; ++i) {
                const place = get(i);
                const parts = place.address.text.replace(/<br\/?>/g, ", ").split(", ");
                list.push({
                    name: parts[0],
                    detail: parts.slice(1).join(", "),
                    coordinate: place.coordinate
                });
            }
            nav.results = list;
        }
        onStatusChanged: {
            if (status === GeocodeModel.Error) {
                console.warn("Search:", errorString);
                nav.searchMessage = qsTr("Search failed. Check the internet connection.");
            } else if (status === GeocodeModel.Ready && count === 0) {
                nav.searchMessage = qsTr("Nothing found");
            }
        }
    }
}
