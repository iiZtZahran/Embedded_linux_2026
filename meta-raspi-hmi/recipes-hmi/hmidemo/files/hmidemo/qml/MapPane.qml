pragma ComponentBehavior: Bound
import QtQuick
import QtLocation
import QtPositioning

// The map with search and route guidance.
Item {
    id: pane

    property bool following: true
    property bool searchOpen: false
    property var pin: QtPositioning.coordinate() // Place that was held down
    signal settingsRequested(string section)

    function zoom(step: real) {
        map.zoomLevel = Math.max(3, Math.min(19, map.zoomLevel + step));
    }

    function follow() {
        following = true;
        map.zoomLevel = Navigator.active ? 17 : 16;
        center();
    }

    function center() {
        if (!following)
            return;
        map.center = Navigator.position;
        map.bearing = Store.headingUp ? Navigator.heading : 0;
    }

    function openSearch() {
        searchOpen = true;
        searchField.input.forceActiveFocus();
    }

    function closeSearch() {
        searchOpen = false;
        searchField.text = "";
        Navigator.clearSearch();
        pane.forceActiveFocus();
    }

    function choose(coordinate: var, name: string) {
        closeSearch();
        if (!Navigator.positionKnown) {
            // Show the place, to start from there with "I am here".
            pin = coordinate;
            following = false;
            map.zoomLevel = 14;
            map.center = coordinate;
            return;
        }
        pin = QtPositioning.coordinate();
        Navigator.routeTo(coordinate, name);
    }

    clip: true

    Connections {
        target: Navigator

        function onPositionChanged() { pane.center(); }
        function onHeadingChanged() { pane.center(); }
        function onStateChanged() {
            if (Navigator.state === Navigator.Preview) {
                pane.following = false;
                map.bearing = 0;
                // Larger than the route, as the cards cover the edges of the map.
                const area = QtPositioning.rectangle(Navigator.path);
                const center = area.center;
                const height = Math.max(area.height, 0.002);
                map.fitViewportToGeoShape(QtPositioning.rectangle(
                    QtPositioning.coordinate(center.latitude - height * 0.1, center.longitude),
                    Math.max(area.width, 0.002) * 1.35, height * 1.8), 0);
            } else if (Navigator.state === Navigator.Active) {
                pane.follow();
            }
        }
    }

    Connections {
        target: Store
        function onHeadingUpChanged() { pane.follow(); }
    }

    // The map works in real pixels, so that the tiles stay sharp, while the
    // rest of the interface is scaled.
    Map {
        id: map

        width: pane.width * Theme.scale
        height: pane.height * Theme.scale
        scale: 1 / Theme.scale
        transformOrigin: Item.TopLeft
        plugin: Navigator.plugin
        activeMapType: supportedMapTypes[supportedMapTypes.length - 1] // the custom server
        center: QtPositioning.coordinate(51.5007, -0.1246)
        zoomLevel: Navigator.positionKnown ? 16 : 11
        minimumZoomLevel: 3
        maximumZoomLevel: 19
        tilt: Store.headingUp && pane.following ? 40 : 0
        color: "#dddddd"
        copyrightsVisible: false // Shown by the label below, outside the night colours.

        layer.enabled: Theme.night
        layer.effect: ShaderEffect {
            fragmentShader: "qrc:/qt/qml/HmiDemo/shaders/night.frag.qsb"
        }

        Component.onCompleted: pane.center()

        MapPolyline {
            line.width: 11 * Theme.scale
            line.color: "#0b4cb8"
            path: Navigator.path
            visible: Navigator.path.length > 1
        }
        MapPolyline {
            line.width: 7 * Theme.scale
            line.color: "#2f86ff"
            path: Navigator.path
            visible: Navigator.path.length > 1
        }

        DragHandler {
            id: drag
            property point last
            target: null
            onActiveChanged: {
                last = Qt.point(0, 0);
                if (active)
                    pane.following = false;
            }
            onActiveTranslationChanged: {
                const now = activeTranslation;
                map.pan(last.x - now.x, last.y - now.y);
                last = Qt.point(now.x, now.y);
            }
        }
        PinchHandler {
            property point place
            property var anchor
            target: null
            onActiveChanged: {
                if (active) {
                    place = centroid.position;
                    anchor = map.toCoordinate(place, false);
                }
            }
            onScaleChanged: delta => {
                pane.zoom(Math.log2(delta));
                if (pane.following)
                    pane.center();
                else if (anchor)
                    map.alignCoordinateToPoint(anchor, centroid.position);
            }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => pane.zoom(event.angleDelta.y / 240)
        }
        TapHandler {
            onTapped: {
                pane.closeSearch();
                pane.pin = QtPositioning.coordinate();
            }
            onLongPressed: pane.pin = map.toCoordinate(point.position)
        }
    }

    // Markers are outside the map, so that the night colours do not reach them.
    component Marker: Item {
        id: marker
        property var coordinate
        readonly property point place: {
            map.center; map.zoomLevel; map.bearing; map.tilt; map.width; map.height;
            return coordinate.isValid ? map.fromCoordinate(coordinate, false) : Qt.point(-999, -999);
        }
        x: place.x / Theme.scale
        y: place.y / Theme.scale
        visible: coordinate.isValid && !isNaN(place.x)
    }

    Marker {
        coordinate: Navigator.state === Navigator.Idle ? QtPositioning.coordinate()
                                                       : Navigator.destination
        Icon { x: -17; y: -34; size: 34; name: "map-pin"; color: Theme.bad }
    }
    Marker {
        coordinate: pane.pin
        Icon { x: -17; y: -34; size: 34; name: "map-pin"; color: Theme.accent }
    }
    Marker {
        coordinate: Navigator.position
        visible: Navigator.positionKnown
        rotation: Navigator.heading - map.bearing
        Rectangle { x: -19; y: -19; width: 38; height: 38; radius: 19; color: Qt.alpha(Theme.accent, 0.25) }
        Rectangle {
            x: -14; y: -14; width: 28; height: 28; radius: 14
            color: Theme.accent
            border.color: "#ffffff"
            border.width: 2
            Icon { anchors.centerIn: parent; anchors.verticalCenterOffset: -1; size: 16; name: "navigation-2"; color: "#ffffff" }
        }
    }

    Label {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 6
        text: qsTr("© OpenStreetMap contributors")
        font.pixelSize: 10
        color: Theme.textDim
    }

    StatusBar {
        anchors.right: parent.right
        anchors.rightMargin: 10
        y: 10
        onSettingsRequested: section => pane.settingsRequested(section)
    }

    // --- Guidance -----------------------------------------------------------

    Rectangle {
        id: banner
        x: 10
        y: 10
        width: Math.min(290, pane.width - 200)
        height: 74
        radius: Theme.radius
        color: Theme.accent
        visible: Navigator.active

        Icon {
            id: turn
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            size: 40
            name: Navigator.instructionIcon
            color: "#ffffff"
        }
        Column {
            anchors.left: turn.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            Label {
                text: Store.distance(Navigator.maneuverDistance)
                color: "#ffffff"
                strong: true
                font.pixelSize: 21
            }
            Label {
                width: parent.width
                text: Navigator.instruction
                color: "#ffffff"
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                font.pixelSize: 13
                lineHeight: 0.95
            }
        }
    }

    Rectangle {
        id: routeCard
        x: 10
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24 // Leaves the copyright visible.
        width: Math.min(400, pane.width - 74)
        height: 68
        radius: Theme.radius
        color: Theme.panel
        visible: Navigator.state !== Navigator.Idle

        Label {
            anchors.centerIn: parent
            visible: Navigator.state === Navigator.Loading
            text: qsTr("Finding a route…")
            color: Theme.textDim
        }
        Column {
            x: 16
            width: routeButtons.x - 24
            anchors.verticalCenter: parent.verticalCenter
            visible: Navigator.state !== Navigator.Loading
            spacing: 3
            Label {
                width: parent.width
                text: qsTr("%1 min  ·  %2").arg(Math.max(1, Math.round(Navigator.remainingTime / 60)))
                                           .arg(Store.distance(Navigator.remaining))
                strong: true
                font.pixelSize: 17
            }
            Label {
                width: parent.width
                text: Navigator.active
                      ? qsTr("Arrival %1").arg(Store.clockText(Store.now + Navigator.remainingTime * 1000))
                      : Navigator.destinationName
                color: Theme.textDim
                font.pixelSize: 13
            }
        }
        Row {
            id: routeButtons
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            PushButton {
                text: Navigator.active ? qsTr("End") : qsTr("Cancel")
                onClicked: {
                    Navigator.stop();
                    pane.follow();
                }
            }
            PushButton {
                visible: Navigator.state === Navigator.Preview
                active: true
                symbol: "navigation"
                symbolSize: 17
                text: qsTr("Start")
                onClicked: Navigator.start()
            }
        }
    }

    Rectangle {
        x: 10
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24 // Leaves the copyright visible.
        width: Math.min(400, pane.width - 74)
        height: 68
        radius: Theme.radius
        color: Theme.panel
        visible: pane.pin.isValid && !routeCard.visible

        Row {
            anchors.centerIn: parent
            spacing: 10
            PushButton {
                symbol: "locate-fixed"
                symbolSize: 18
                text: qsTr("I am here")
                enabled: !Gps.fix
                onClicked: {
                    Navigator.setPosition(pane.pin);
                    pane.pin = QtPositioning.coordinate();
                    pane.follow();
                }
            }
            PushButton {
                active: true
                enabled: Navigator.positionKnown
                symbol: "route"
                symbolSize: 18
                text: qsTr("Drive there")
                onClicked: pane.choose(pane.pin, qsTr("Marked place"))
            }
        }
    }

    Rectangle {
        x: 10
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        width: Math.min(400, pane.width - 74)
        height: 68
        radius: Theme.radius
        color: Theme.panel
        visible: !Navigator.positionKnown && !pane.pin.isValid

        Label {
            anchors.fill: parent
            anchors.margins: 14
            wrapMode: Text.WordWrap
            text: qsTr("Where are you? Search for your town, or hold a finger on the map.")
        }
    }

    Column {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        spacing: 6
        visible: !pane.searchOpen

        component MapButton: IconButton { fill: Theme.panel }

        MapButton {
            symbol: "compass"
            text: qsTr("Turn the map with the car")
            tint: Store.headingUp ? Theme.accent : Theme.text
            onClicked: Store.headingUp = !Store.headingUp
        }
        MapButton {
            symbol: "locate-fixed"
            text: qsTr("Show my position")
            tint: pane.following ? Theme.accent : Theme.text
            onClicked: pane.follow()
        }
        MapButton { symbol: "plus"; text: qsTr("Zoom in"); onClicked: pane.zoom(1) }
        MapButton { symbol: "minus"; text: qsTr("Zoom out"); onClicked: pane.zoom(-1) }
    }

    // --- Search -------------------------------------------------------------

    Rectangle {
        anchors.fill: parent
        visible: pane.searchOpen
        color: Theme.background
        opacity: 0.97
        MouseArea {
            anchors.fill: parent
            onClicked: pane.closeSearch()
        }
    }

    Field {
        id: searchField
        x: 10
        y: 10
        width: pane.searchOpen ? pane.width - 72 : Math.min(230, pane.width - 200)
        color: pane.searchOpen ? Theme.card : Theme.panel
        visible: !Navigator.active && Navigator.state !== Navigator.Loading
        symbol: "search"
        placeholder: qsTr("Where to?")
        input.onActiveFocusChanged: {
            if (input.activeFocus)
                pane.searchOpen = true;
        }
        onAccepted: Navigator.search(text)
    }

    IconButton {
        anchors.left: searchField.right
        anchors.leftMargin: 8
        y: 10
        visible: pane.searchOpen
        symbol: "x"
        text: qsTr("Close search")
        onClicked: pane.closeSearch()
    }

    ListView {
        readonly property bool showRecents: Navigator.results.length === 0
                                            && !Navigator.searching && Navigator.searchMessage === ""
        x: 10
        y: 62
        width: pane.width - 20
        height: pane.height - y
        visible: pane.searchOpen
        clip: true
        model: showRecents ? Store.recents : Navigator.results
        header: Label {
            x: 8
            height: visible ? 30 : 0
            visible: text !== ""
            text: Navigator.searching ? qsTr("Searching…")
                : Navigator.searchMessage !== "" ? Navigator.searchMessage
                : Navigator.results.length > 0 ? ""
                : Store.recents.length > 0 ? qsTr("Recent")
                : qsTr("Type a place or an address. You can also hold a finger on the map.")
            color: Theme.textDim
        }
        delegate: PlaceRow {
            width: ListView.view.width
            symbol: ListView.view.showRecents ? "history" : "map-pin"
            onClicked: pane.choose(modelData.coordinate
                                   ?? QtPositioning.coordinate(modelData.latitude, modelData.longitude),
                                   modelData.name)
        }
    }

    component PlaceRow: MouseArea {
        id: place
        required property var modelData
        property string symbol
        height: 50

        Rectangle {
            anchors.fill: parent
            radius: 10
            color: place.pressed ? Theme.cardPressed : "transparent"
        }
        Icon {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            size: 20
            name: place.symbol
            color: Theme.textDim
        }
        Column {
            x: 44
            width: parent.width - 54
            anchors.verticalCenter: parent.verticalCenter
            Label { width: parent.width; text: place.modelData.name; strong: true }
            Label {
                width: parent.width
                visible: text !== ""
                text: place.modelData.detail ?? ""
                color: Theme.textDim
                font.pixelSize: 12
            }
        }
    }
}
