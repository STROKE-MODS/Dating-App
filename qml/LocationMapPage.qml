import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import QtPositioning 5.15

Rectangle {
    id: locationMapPage

    property var    stackView:     null
    property int    otherUserId:   -1
    property string otherUserName: "Match"
    property int    myUserId:      -1

    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false
    color: isDark ? "#120D22" : "#F0F4FF"
    Behavior on color { ColorAnimation { duration: 250 } }

    readonly property color pink:    "#E8375A"
    readonly property color purple:  "#7C3AED"
    readonly property color dark:    isDark ? "#EDE8FF" : "#1A1A2E"
    readonly property color sub:     isDark ? "#8A80A8" : "#6B7280"
    readonly property color surface: isDark ? "#1E1535" : "#FFFFFF"
    readonly property color green:   "#10B981"

    // ── Location state ────────────────────────────────────────────────────────
    property double myLat:      0
    property double myLng:      0
    property double theirLat:   0
    property double theirLng:   0
    property double distanceKm: 0
    property bool   locating:   true
    property string locError:   ""

    // GPS positioner
    PositionSource {
        id: posSource
        active: true
        updateInterval: 10000

        onPositionChanged: {
            var coord = posSource.position.coordinate
            if (coord.isValid) {
                myLat = coord.latitude
                myLng = coord.longitude
                // Save to DB
                profileManager.updateLocation(myUserId, myLat, myLng)
                loadTheirLocation()
                locating = false
            }
        }

        onSourceErrorChanged: {
            if (sourceError !== PositionSource.NoError) {
                locError = "GPS unavailable. Using saved location."
                // Fall back to saved profile location
                var p = profileManager.getProfile(myUserId)
                myLat = p.latitude || 0
                myLng = p.longitude || 0
                loadTheirLocation()
                locating = false
            }
        }
    }

    function loadTheirLocation() {
        var p = profileManager.getProfile(otherUserId)
        theirLat = p.latitude  || 0
        theirLng = p.longitude || 0
        if (myLat !== 0 && theirLat !== 0) {
            distanceKm = profileManager.getDistanceKm(myLat, myLng, theirLat, theirLng)
        }
    }

    function openGoogleMaps() {
        var url = "https://www.google.com/maps/dir/?api=1" +
                  "&origin=" + myLat + "," + myLng +
                  "&destination=" + theirLat + "," + theirLng +
                  "&travelmode=driving"
        Qt.openUrlExternally(url)
    }

    function openGoogleMapsNearbyCafes() {
        var midLat = (myLat + theirLat) / 2
        var midLng = (myLng + theirLng) / 2
        var url = "https://www.google.com/maps/search/cafe/@" + midLat + "," + midLng + ",14z"
        Qt.openUrlExternally(url)
    }

    Component.onCompleted: {
        posSource.start()
        // Also load saved location immediately while GPS acquires
        var p = profileManager.getProfile(myUserId)
        if (p.latitude && p.latitude !== 0) {
            myLat = p.latitude
            myLng = p.longitude
            loadTheirLocation()
            locating = false
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── Header ───────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true; height: 64
            color: surface; border.color: isDark ? "#2E2450" : "#F0F0F8"; border.width: 1

            RowLayout {
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                spacing: 12

                Rectangle {
                    width: 36; height: 36; radius: 10
                    color: isDark ? "#2A1F42" : "#F3F4F6"
                    Text { anchors.centerIn: parent; text: "←"; font.pixelSize: 18; color: dark }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (locationMapPage.stackView) locationMapPage.stackView.pop()
                            else if (typeof mainStackView !== "undefined") mainStackView.pop()
                        }
                    }
                }

                Column {
                    spacing: 2
                    Text { text: "📍 Location"; font.pixelSize: 17; font.weight: Font.Bold; color: dark }
                    Text { text: "You & " + otherUserName; font.pixelSize: 11; color: sub }
                }
                Item { Layout.fillWidth: true }

                // Refresh GPS
                Rectangle {
                    width: 36; height: 36; radius: 10
                    color: isDark ? "#2A1F42" : "#F3F4F6"
                    Text { anchors.centerIn: parent; text: "↻"; font.pixelSize: 16; color: purple }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { locating = true; posSource.update() }
                    }
                }
            }
        }

        ScrollView {
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true

            Column {
                width: locationMapPage.width
                spacing: 0
                topPadding: 20
                bottomPadding: 24

                // ── Loading ───────────────────────────────────────────────
                Item {
                    width: parent.width; height: 120
                    visible: locating

                    Column {
                        anchors.centerIn: parent; spacing: 12
                        BusyIndicator { anchors.horizontalCenter: parent.horizontalCenter; running: true }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Getting your location..."; font.pixelSize: 14; color: sub }
                    }
                }

                // ── Error notice ──────────────────────────────────────────
                Rectangle {
                    width: parent.width - 40; x: 20
                    height: locError !== "" ? 40 : 0
                    visible: locError !== ""
                    radius: 10; color: "#FFF7ED"; border.color: "#FED7AA"; border.width: 1
                    Text { anchors.centerIn: parent; text: "⚠️  " + locError; font.pixelSize: 12; color: "#EA580C" }
                }

                Item { width: 1; height: locError !== "" ? 12 : 0; visible: locError !== "" }

                // ── Distance card ─────────────────────────────────────────
                Rectangle {
                    width: parent.width - 40; x: 20
                    height: distanceCol.implicitHeight + 32
                    radius: 20; color: surface
                    border.color: isDark ? "#2E2450" : "#F0F0F8"; border.width: 1
                    visible: !locating

                    // Gradient top strip
                    Rectangle {
                        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                        height: 6; radius: 20
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: pink }
                            GradientStop { position: 1; color: purple }
                        }
                    }

                    Column {
                        id: distanceCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
                        anchors.topMargin: 24
                        spacing: 16

                        // Avatars with distance
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 0

                            // My avatar
                            Column {
                                spacing: 8
                                Rectangle {
                                    width: 60; height: 60; radius: 30
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: pink }
                                        GradientStop { position: 1; color: "#FF6B8A" }
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        text: authManager.currentUsername.charAt(0).toUpperCase()
                                        font.pixelSize: 22; font.weight: Font.Bold; color: "#FFF"
                                    }
                                    // GPS dot
                                    Rectangle {
                                        width: 14; height: 14; radius: 7; color: green
                                        border.color: surface; border.width: 2
                                        anchors.right: parent.right; anchors.bottom: parent.bottom
                                    }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "You"; font.pixelSize: 11; color: sub
                                }
                            }

                            // Distance connector
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                width: 100

                                Rectangle {
                                    width: parent.width; height: 2
                                    color: isDark ? "#3A2A5A" : "#E5E7EB"
                                    anchors.horizontalCenter: parent.horizontalCenter

                                    // Animated dot on the line
                                    Rectangle {
                                        width: 8; height: 8; radius: 4; color: pink
                                        anchors.verticalCenter: parent.verticalCenter
                                        SequentialAnimation on x {
                                            loops: Animation.Infinite
                                            NumberAnimation { to: parent.parent.width - 8; duration: 1500; easing.type: Easing.InOutSine }
                                            NumberAnimation { to: 0; duration: 1500; easing.type: Easing.InOutSine }
                                        }
                                    }
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: distanceKm < 1
                                          ? Math.round(distanceKm * 1000) + " m"
                                          : distanceKm.toFixed(1) + " km"
                                    font.pixelSize: 13; font.weight: Font.Bold; color: pink
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: distanceKm < 0.5 ? "Very close! 🔥" :
                                          distanceKm < 5   ? "Nearby 💕" :
                                          distanceKm < 20  ? "Same city 🏙️" :
                                          distanceKm < 100 ? "Short trip 🚗" : "Far away ✈️"
                                    font.pixelSize: 10; color: sub
                                }
                            }

                            // Their avatar
                            Column {
                                spacing: 8
                                Rectangle {
                                    width: 60; height: 60; radius: 30
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: purple }
                                        GradientStop { position: 1; color: "#9B7DE8" }
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        text: otherUserName.charAt(0).toUpperCase()
                                        font.pixelSize: 22; font.weight: Font.Bold; color: "#FFF"
                                    }
                                    // Location dot
                                    Rectangle {
                                        width: 14; height: 14; radius: 7
                                        color: theirLat !== 0 ? green : sub
                                        border.color: surface; border.width: 2
                                        anchors.right: parent.right; anchors.bottom: parent.bottom
                                    }
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: otherUserName; font.pixelSize: 11; color: sub
                                    width: 70; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
                                }
                            }
                        }

                        // Location details
                        Rectangle {
                            width: parent.width; height: 48; radius: 12
                            color: isDark ? "#2A1F42" : "#F8F4FF"
                            border.color: isDark ? "#3A2A5A" : "#E8E0FF"; border.width: 1

                            Row {
                                anchors.centerIn: parent; spacing: 10
                                Text { text: "📍"; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                    Text {
                                        text: myLat !== 0
                                              ? myLat.toFixed(4) + ", " + myLng.toFixed(4)
                                              : "Location not available"
                                        font.pixelSize: 12; font.weight: Font.Medium; color: dark
                                    }
                                    Text { text: "Your coordinates"; font.pixelSize: 10; color: sub }
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width; height: 48; radius: 12
                            color: isDark ? "#1A1535" : "#F4F2FC"
                            border.color: isDark ? "#2E2450" : "#E5E0FF"; border.width: 1
                            visible: theirLat !== 0

                            Row {
                                anchors.centerIn: parent; spacing: 10
                                Text { text: "📍"; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                    Text {
                                        text: theirLat.toFixed(4) + ", " + theirLng.toFixed(4)
                                        font.pixelSize: 12; font.weight: Font.Medium; color: dark
                                    }
                                    Text { text: otherUserName + "'s last known location"; font.pixelSize: 10; color: sub }
                                }
                            }
                        }

                        Text {
                            width: parent.width; text: otherUserName + " hasn't shared their location yet"
                            font.pixelSize: 13; color: sub; horizontalAlignment: Text.AlignHCenter
                            visible: theirLat === 0
                        }
                    }
                }

                Item { height: 16 }

                // ── Action buttons ────────────────────────────────────────
                Column {
                    width: parent.width - 40; x: 20
                    spacing: 12
                    visible: !locating

                    // Google Maps directions
                    Rectangle {
                        width: parent.width; height: 56; radius: 16
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#4285F4" }
                            GradientStop { position: 1; color: "#34A853" }
                        }
                        opacity: theirLat !== 0 ? 1.0 : 0.4

                        Row {
                            anchors.centerIn: parent; spacing: 12
                            Text { text: "🗺️"; font.pixelSize: 22; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Text { text: "Get Directions"; font.pixelSize: 15; font.weight: Font.Bold; color: "#FFF" }
                                Text { text: "Open Google Maps"; font.pixelSize: 11; color: "#FFFFFFAA" }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            enabled: theirLat !== 0
                            onClicked: locationMapPage.openGoogleMaps()
                        }
                    }

                    // Nearby cafes
                    Rectangle {
                        width: parent.width; height: 56; radius: 16
                        color: surface
                        border.color: isDark ? "#2E2450" : "#F0F0F8"; border.width: 1

                        Row {
                            anchors.centerIn: parent; spacing: 12
                            Text { text: "☕"; font.pixelSize: 22; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Text { text: "Find Nearby Cafés"; font.pixelSize: 15; font.weight: Font.DemiBold; color: dark }
                                Text { text: "Midpoint between you both"; font.pixelSize: 11; color: sub }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: locationMapPage.openGoogleMapsNearbyCafes()
                        }
                    }

                    // Nearby restaurants
                    Rectangle {
                        width: parent.width; height: 56; radius: 16
                        color: surface
                        border.color: isDark ? "#2E2450" : "#F0F0F8"; border.width: 1

                        Row {
                            anchors.centerIn: parent; spacing: 12
                            Text { text: "🍽️"; font.pixelSize: 22; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Text { text: "Find Restaurants"; font.pixelSize: 15; font.weight: Font.DemiBold; color: dark }
                                Text { text: "Near your midpoint"; font.pixelSize: 11; color: sub }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var midLat = (myLat + theirLat) / 2
                                var midLng = (myLng + theirLng) / 2
                                Qt.openUrlExternally("https://www.google.com/maps/search/restaurant/@" + midLat + "," + midLng + ",14z")
                            }
                        }
                    }

                    // Parks
                    Rectangle {
                        width: parent.width; height: 56; radius: 16
                        color: surface
                        border.color: isDark ? "#2E2450" : "#F0F0F8"; border.width: 1

                        Row {
                            anchors.centerIn: parent; spacing: 12
                            Text { text: "🌳"; font.pixelSize: 22; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Text { text: "Find Parks"; font.pixelSize: 15; font.weight: Font.DemiBold; color: dark }
                                Text { text: "Outdoor spots near you both"; font.pixelSize: 11; color: sub }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var midLat = (myLat + theirLat) / 2
                                var midLng = (myLng + theirLng) / 2
                                Qt.openUrlExternally("https://www.google.com/maps/search/park/@" + midLat + "," + midLng + ",14z")
                            }
                        }
                    }
                }

                Item { height: 16 }

                // ── Privacy notice ────────────────────────────────────────
                Rectangle {
                    width: parent.width - 40; x: 20
                    height: privacyTxt.implicitHeight + 24
                    radius: 12
                    color: isDark ? "#1A1535" : "#F8F4FF"
                    border.color: isDark ? "#2E2450" : "#E8E0FF"; border.width: 1

                    Text {
                        id: privacyTxt
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                        text: "🔒  Your location is only shared with people you've matched with. " +
                              "It updates automatically when you open this screen."
                        font.pixelSize: 11; color: sub
                        wrapMode: Text.WordWrap; lineHeight: 1.5
                    }
                }

                Item { height: 24 }
            }
        }
    }
}
