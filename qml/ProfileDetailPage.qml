import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: profileDetailPage
    color: "#FAFAFA"

    property var    stackView:     null
    property int    matchUserId:   -1
    property real   matchScore:    0
    property string displayName:   ""
    property int    profileAge:    0
    property string profileCity:   ""
    property string profileGender: ""

    readonly property color pink:      "#E8375A"
    readonly property color pinkLight: "#FF6B8A"
    readonly property color dark:      "#1A1A2E"
    readonly property color sub:       "#6B7280"
    readonly property color surface:   "#FFFFFF"
    readonly property color green:     "#10B981"
    readonly property color rose:      "#FF3B6E"
    readonly property color mid:       "#5C3A5F"
    readonly property color amber:     "#F59E0B"

    property var    profile:    ({})
    property var    traits:     ({})
    property var    analyticsWeights: []
    property bool   loading:    true
    property string pageError:  ""
    property string chatStatus: "none"
    property bool   showAnalytics: false

    // ── Dynamic scale for analytics bars ──────────────────────────────────────
    property real chartMax: {
        var m = 1.2
        for (var i = 0; i < analyticsWeights.length; i++) {
            var v = analyticsWeights[i] ? (analyticsWeights[i].value || 1.0) : 1.0
            if (v > m) m = v
        }
        return Math.ceil(m * 1.15 * 10) / 10
    }
    property real chartMin: {
        var mn = 1.0
        for (var i = 0; i < analyticsWeights.length; i++) {
            var v = analyticsWeights[i] ? (analyticsWeights[i].value || 1.0) : 1.0
            if (v < mn) mn = v
        }
        return Math.max(0, Math.floor((mn - 0.2) * 10) / 10)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── Top bar ────────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            height: 60
            color: surface
            border.color: "#F0F0F8"; border.width: 1

            RowLayout {
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                spacing: 12

                Rectangle {
                    width: 36; height: 36; radius: 10; color: "#F3F4F6"
                    Text { anchors.centerIn: parent; text: "←"; font.pixelSize: 18; color: "#374151" }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (profileDetailPage.stackView && profileDetailPage.stackView.pop)
                                profileDetailPage.stackView.pop()
                            else if (typeof mainStackView !== "undefined" && mainStackView)
                                mainStackView.pop()
                        }
                    }
                }

                Text {
                    text: profileDetailPage.displayName || profile.display_name || "Profile"
                    font.pixelSize: 18; font.weight: Font.DemiBold; color: dark
                    Layout.fillWidth: true
                }
            }
        }

        // ── Error bar ──────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            height: pageError !== "" ? 40 : 0; visible: height > 0
            color: "#FEE2E2"; border.color: "#FECACA"
            Text { anchors.centerIn: parent; text: pageError; color: "#EF4444"; font.pixelSize: 13 }
        }

        // ── Content ────────────────────────────────────────────────────────────
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            ColumnLayout {
                width: profileDetailPage.width
                spacing: 0

                BusyIndicator {
                    Layout.alignment: Qt.AlignHCenter
                    running: loading; visible: loading
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.margins: 24
                    spacing: 20
                    visible: !loading

                    // ── Hero avatar ──────────────────────────────────────────────
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 130; height: 130; radius: 65; clip: true
                        gradient: Gradient {
                            GradientStop { position: 0; color: scoreBadgeColor() }
                            GradientStop { position: 1; color: "#FF6B8A" }
                        }

                        Image {
                            id: detailPhoto
                            anchors.fill: parent
                            property string imgPath: profile.image_path || ""
                            property string safeSource: {
                                var p = imgPath
                                if (!p || p === "") return ""
                                var l = p.toLowerCase()
                                if (l.endsWith(".webp") || l.endsWith(".avif") || l.endsWith(".heic") || l.endsWith(".heif")) return ""
                                return p.startsWith("file:") ? p : "file:///" + p
                            }
                            source: safeSource
                            fillMode: Image.PreserveAspectCrop
                            visible: safeSource !== "" && status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            text: (profileDetailPage.displayName || profile.display_name || "?").charAt(0).toUpperCase()
                            font.pixelSize: 48; font.weight: Font.Bold; color: "#FFF"
                            visible: detailPhoto.safeSource === "" || detailPhoto.status !== Image.Ready
                        }
                    }

                    // ── Name + age ───────────────────────────────────────────────
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: (profileDetailPage.displayName || profile.display_name || "Unknown")
                              + "  ·  " + (profileDetailPage.profileAge || profile.age || "?")
                        font.pixelSize: 24; font.weight: Font.Bold; color: dark
                    }

                    // Gender + city chips
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 10
                        Repeater {
                            model: [
                                profileDetailPage.profileGender || profile.gender || "",
                                (profileDetailPage.profileCity || profile.city) ? "📍 " + (profileDetailPage.profileCity || profile.city) : ""
                            ].filter(function(x) { return x !== "" })
                            delegate: Rectangle {
                                height: 28; width: chipTxt.width + 20; radius: 14; color: "#F3F4F6"
                                Text { id: chipTxt; anchors.centerIn: parent; text: modelData; font.pixelSize: 13; color: sub }
                            }
                        }
                    }
                    // ── Following / Followers / Member since ─────────────
                                        Row {
                                            Layout.alignment: Qt.AlignHCenter
                                            spacing: 20

                                            property int    following:   profileManager.getFollowingCount(matchUserId)
                                            property int    followers:   profileManager.getFollowersCount(matchUserId)
                                            property string memberSince: {
                                                var d = profileManager.getMemberSince(matchUserId)
                                                return d ? d.substring(0, 7) : "—"
                                            }

                                            Column {
                                                spacing: 4
                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: parent.parent.following
                                                    font.pixelSize: 18; font.weight: Font.Bold; color: dark
                                                }
                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: "Following"; font.pixelSize: 11; color: sub
                                                }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        var nav = getNav()
                                                        if (nav) nav.push("qrc:/qml/FollowListPage.qml", {
                                                            userId: matchUserId,
                                                            listType: "following", stackView: nav })
                                                    }
                                                }
                                            }

                                            Rectangle { width: 1; height: 36; color: "#E5E7EB"; anchors.verticalCenter: parent.verticalCenter }

                                            Column {
                                                spacing: 4
                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: parent.parent.followers
                                                    font.pixelSize: 18; font.weight: Font.Bold; color: dark
                                                }
                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: "Followers"; font.pixelSize: 11; color: sub
                                                }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        var nav = getNav()
                                                        if (nav) nav.push("qrc:/qml/FollowListPage.qml", {
                                                            userId: matchUserId,
                                                            listType: "followers", stackView: nav })
                                                    }
                                                }
                                            }

                                            Rectangle { width: 1; height: 36; color: "#E5E7EB"; anchors.verticalCenter: parent.verticalCenter }

                                            Column {
                                                spacing: 4
                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: parent.parent.memberSince
                                                    font.pixelSize: 18; font.weight: Font.Bold; color: dark
                                                }
                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: "Member Since"; font.pixelSize: 11; color: sub
                                                }
                                            }
                                        }
                    // ── Match score card ─────────────────────────────────────────
                    Rectangle {
                        Layout.fillWidth: true
                        height: 72; radius: 16
                        color: surface; border.color: "#F0F0F8"

                        Row {
                            anchors.centerIn: parent; spacing: 20

                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Text {
                                    text: profileManager.getMatchMode(authManager.currentUserId) === "opposite"
                                          ? "Opposite Match" : "Similar Match"
                                    font.pixelSize: 12; color: sub; anchors.horizontalCenter: parent.horizontalCenter
                                }
                                Text {
                                    text: Math.round(profileDetailPage.matchScore * 100) + "%"
                                    font.pixelSize: 28; font.weight: Font.Bold; color: green
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }

                            Rectangle { width: 1; height: 40; color: "#F0F0F8" }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Text { text: "Compatibility"; font.pixelSize: 12; color: sub; anchors.horizontalCenter: parent.horizontalCenter }
                                Text {
                                    text: profileDetailPage.matchScore > 0.8 ? "Excellent" :
                                          profileDetailPage.matchScore > 0.6 ? "Good" : "Moderate"
                                    font.pixelSize: 16; font.weight: Font.DemiBold
                                    color: profileDetailPage.matchScore > 0.8 ? green :
                                           profileDetailPage.matchScore > 0.6 ? "#F59E0B" : pink
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }
                        }
                    }

                    // ── Bio ──────────────────────────────────────────────────────
                    Rectangle {
                        Layout.fillWidth: true
                        radius: 16; color: surface; border.color: "#F0F0F8"
                        implicitHeight: bioCol.implicitHeight + 28
                        visible: (profile.bio || "") !== ""

                        Column {
                            id: bioCol
                            anchors { fill: parent; margins: 20 }
                            spacing: 10
                            Text { text: "About"; font.pixelSize: 13; font.weight: Font.DemiBold; color: sub }
                            Text {
                                width: parent.width
                                text: profile.bio || ""
                                font.pixelSize: 15; color: dark
                                wrapMode: Text.WordWrap; lineHeight: 1.5
                            }
                        }
                    }

                    // ── Traits ───────────────────────────────────────────────────
                    Rectangle {
                        Layout.fillWidth: true
                        radius: 16; color: surface; border.color: "#F0F0F8"
                        implicitHeight: traitsDetailCol.implicitHeight + 28

                        Column {
                            id: traitsDetailCol
                            anchors { fill: parent; margins: 20 }
                            spacing: 14

                            Text { text: "Personality"; font.pixelSize: 13; font.weight: Font.DemiBold; color: sub }

                            Repeater {
                                model: traitRows()
                                delegate: Column {
                                    width: parent.width; spacing: 5
                                    Row {
                                        width: parent.width
                                        Text { text: modelData.label; font.pixelSize: 13; color: dark; width: parent.width - traitVal.width - 10 }
                                        Text { id: traitVal; text: modelData.value; font.pixelSize: 13; font.weight: Font.Bold; color: pink }
                                    }
                                    Rectangle {
                                        width: parent.width; height: 8; radius: 4; color: "#F3F4F6"
                                        Rectangle {
                                            width: parent.width * (modelData.value / 100)
                                            height: parent.height; radius: 4
                                            gradient: Gradient {
                                                orientation: Gradient.Horizontal
                                                GradientStop { position: 0; color: pink }
                                                GradientStop { position: 1; color: pinkLight }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── ML Analytics toggle button ───────────────────────────────
                    Rectangle {
                        Layout.fillWidth: true
                        height: 44; radius: 10
                        color: showAnalytics ? "#EDE9FE" : "#F3F4F6"
                        border.color: showAnalytics ? "#A78BFA" : "transparent"; border.width: 1

                        Row {
                            anchors.centerIn: parent; spacing: 8
                            Text { text: "📊"; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                            Text {
                                text: showAnalytics ? "Hide ML Analytics" : "Show ML Analytics"
                                font.pixelSize: 14; font.weight: Font.DemiBold
                                color: showAnalytics ? "#7C3AED" : dark
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text { text: showAnalytics ? "▲" : "▼"; font.pixelSize: 11; color: sub; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: showAnalytics = !showAnalytics
                        }
                    }

                    // ── ML Analytics panel — pure QML bars, no QtCharts ──────────
                    Rectangle {
                        Layout.fillWidth: true
                        radius: 16; color: surface; border.color: "#F0F0F8"
                        height: showAnalytics ? analyticsInner.implicitHeight + 48 : 0
                        visible: showAnalytics
                        clip: true
                        Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

                        Column {
                            id: analyticsInner
                            anchors { left: parent.left; right: parent.right; top: parent.top }
                            anchors.margins: 20
                            spacing: 16

                            Text { text: "ML Trait Weights"; font.pixelSize: 15; font.weight: Font.Bold; color: dark }
                            Text { text: "How the AI has weighted this person's traits"; font.pixelSize: 12; color: sub }

                            // Bar chart
                            Item {
                                width: parent.width
                                height: 200

                                // Y-axis gridlines
                                Repeater {
                                    model: 5
                                    delegate: Item {
                                        width: parent.width; height: 1
                                        property real tickVal: chartMin + (index / 4.0) * (chartMax - chartMin)
                                        y: parent.height - ((tickVal - chartMin) / Math.max(0.01, chartMax - chartMin)) * parent.height
                                        Rectangle { width: parent.width; height: 1; color: index === 0 ? "#D0C0D0" : "#F0E8F0" }
                                        Text { text: tickVal.toFixed(1); font.pixelSize: 8; color: sub; anchors.right: parent.left; anchors.rightMargin: 3; anchors.verticalCenter: parent.verticalCenter }
                                    }
                                }

                                // Bars
                                Row {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left; anchors.leftMargin: 12
                                    anchors.right: parent.right
                                    height: parent.height
                                    spacing: 0

                                    Repeater {
                                        model: profileDetailPage.analyticsWeights
                                        delegate: Item {
                                            width: parent.width / Math.max(1, profileDetailPage.analyticsWeights.length)
                                            height: parent.height

                                            property real val:    modelData ? (modelData.value || 1.0) : 1.0
                                            property real range:  Math.max(0.01, chartMax - chartMin)
                                            property real barH:   Math.max(4, ((val - chartMin) / range) * (parent.height - 30))
                                            property color barCol: val > (chartMax * 0.6) ? rose : val > (chartMax * 0.35) ? amber : "#B06AC4"

                                            Column {
                                                anchors.bottom: parent.bottom
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                spacing: 3

                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: val.toFixed(2); font.pixelSize: 8; font.weight: Font.Bold; color: barCol
                                                }

                                                Rectangle {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    width: Math.max(18, parent.parent.width * 0.5)
                                                    height: barH; radius: 5
                                                    gradient: Gradient {
                                                        GradientStop { position: 0; color: barCol }
                                                        GradientStop { position: 1; color: Qt.darker(barCol, 1.2) }
                                                    }

                                                    property real targetH: barH
                                                    Component.onCompleted: { height = 0; growAnim.start() }
                                                    onTargetHChanged: growAnim.restart()
                                                    NumberAnimation { id: growAnim; target: parent; property: "height"; to: parent.targetH; duration: 550 + index*70; easing.type: Easing.OutCubic }

                                                    Rectangle { width: parent.width*0.4; height: parent.height*0.45; anchors { top: parent.top; left: parent.left; margins: 2 } radius: 3; color: "#30FFFFFF" }
                                                }

                                                Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: modelData ? (modelData.label || "") : ""
                                                    font.pixelSize: 8; color: sub
                                                    width: parent.parent.width - 2
                                                    horizontalAlignment: Text.AlignHCenter
                                                    wrapMode: Text.WordWrap
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Weight list
                            Repeater {
                                model: profileDetailPage.analyticsWeights
                                delegate: Rectangle {
                                    width: parent.width; height: 44; radius: 8
                                    color: index % 2 === 0 ? "#FDF7FF" : surface

                                    property real val:    modelData ? (modelData.value || 1.0) : 1.0
                                    property real range:  Math.max(0.01, chartMax - chartMin)
                                    property real pct:    Math.min(1.0, (val - chartMin) / range)
                                    property color bCol:  val > (chartMax*0.6) ? rose : val > (chartMax*0.35) ? amber : "#B06AC4"

                                    Row {
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                                        anchors.leftMargin: 12; anchors.rightMargin: 12
                                        spacing: 10

                                        Text { width: 80; text: modelData ? (modelData.label || "") : ""; font.pixelSize: 12; font.weight: Font.Medium; color: dark; anchors.verticalCenter: parent.verticalCenter }

                                        Rectangle {
                                            width: parent.width - 80 - 54 - 20; height: 7; radius: 4; color: "#F0E8F0"
                                            anchors.verticalCenter: parent.verticalCenter
                                            Rectangle {
                                                width: 0; height: parent.height; radius: 4; color: bCol
                                                Component.onCompleted: { width = 0; fAnim.start() }
                                                NumberAnimation { id: fAnim; target: parent; property: "width"; to: parent.parent.width * pct; duration: 600 + index*50; easing.type: Easing.OutCubic }
                                            }
                                        }

                                        Rectangle {
                                            width: 50; height: 24; radius: 12
                                            color: bCol + "20"; border.color: bCol + "60"; border.width: 1
                                            anchors.verticalCenter: parent.verticalCenter
                                            Text { anchors.centerIn: parent; text: val.toFixed(3); font.pixelSize: 10; font.weight: Font.Bold; color: bCol }
                                        }
                                    }
                                }
                            }

                            Text {
                                width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.5
                                text: "These weights show how the AI has learned to rank this person for you. Higher weight = more important trait for your matches."
                                font.pixelSize: 12; color: sub; font.italic: true
                            }

                            Item { height: 8 }
                        }
                    }

                    Item { height: 8 }
                }
            }
        }

        // ── Action bar ─────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            height: 76; color: surface
            border.color: "#F0F0F8"; border.width: 1

            Row {
                            anchors { fill: parent; margins: 16 }
                            spacing: 8

                            // Pass
                            Rectangle {
                                width: (parent.width - 48) / 5; height: 44; radius: 10
                    color: "#F9FAFB"; border.color: "#E5E7EB"; border.width: 1
                    Row { anchors.centerIn: parent; spacing: 6
                        Text { text: "✕"; font.pixelSize: 16; color: "#9CA3AF"; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: "Pass"; font.pixelSize: 14; color: sub; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: profileDetailPage.recordAction("decline") }
                }

                // Analytics toggle
                            // Analytics toggle
                Rectangle {
                    width: (parent.width - 48) / 5; height: 44; radius: 10
                    color: showAnalytics ? "#EDE9FE" : "#F3F4F6"
                    border.color: showAnalytics ? "#A78BFA" : "transparent"; border.width: 1
                    Row { anchors.centerIn: parent; spacing: 6
                        Text { text: "📊"; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: "Analytics"; font.pixelSize: 13; font.weight: Font.DemiBold; color: showAnalytics ? "#7C3AED" : dark; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: showAnalytics = !showAnalytics }
                }

                // Chat
                                            // Chat
            Rectangle {
                    width: (parent.width - 48) / 5; height: 44; radius: 10
                    color: chatStatus === "accepted" ? "#DCFCE7" : "#F3F4F6"
                    border.color: chatStatus === "accepted" ? "#BBF7D0" : "transparent"; border.width: 1
                    Row { anchors.centerIn: parent; spacing: 6
                        Text { text: "💬"; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            text: chatStatus === "accepted" ? "Chat" : chatStatus === "pending" ? "Pending" : "Request"
                            font.pixelSize: 13; font.weight: Font.DemiBold
                            color: chatStatus === "accepted" ? green : dark
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: profileDetailPage.requestChat() }
                }
            // Block
                            Rectangle {
                                width: (parent.width - 48) / 5; height: 44; radius: 10
                                color: "#FEF2F2"; border.color: "#FECACA"; border.width: 1
                                Row { anchors.centerIn: parent; spacing: 4
                                    Text { text: "🚫"; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: "Block"; font.pixelSize: 12; font.weight: Font.DemiBold; color: "#EF4444"; anchors.verticalCenter: parent.verticalCenter }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: blockDialog.open() }
                            }

                // Like
                                                            // Like
        Rectangle {
                    width: (parent.width - 48) / 5; height: 44; radius: 10
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: pink }
                        GradientStop { position: 1; color: pinkLight }
                    }
                    Row { anchors.centerIn: parent; spacing: 6
                        Text { text: "♥"; font.pixelSize: 18; color: "#FFF"; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: "Like"; font.pixelSize: 14; font.weight: Font.DemiBold; color: "#FFF"; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: profileDetailPage.recordAction("like") }
                }
            }
        }
    }

    // ── Helper functions ───────────────────────────────────────────────────────
    function scoreBadgeColor() {
        if (matchScore > 0.8) return green
        if (matchScore > 0.6) return "#F59E0B"
        return pink
    }

    function traitRows() {
        var t = traits || {}
        return [
            { label: "Introvertness",   value: t.introvertness || 0 },
            { label: "Adventurous",     value: t.adventurous   || 0 },
            { label: "Career Focus",    value: t.career        || 0 },
            { label: "Tech",            value: t.tech          || 0 },
            { label: "Sports",          value: t.sports        || 0 },
            { label: "Arts",            value: t.arts          || 0 },
            { label: "Travel",          value: t.travel        || 0 }
        ]
    }

    function showToastMsg(title, message) {
        if (typeof appWindow !== "undefined") appWindow.showToast(title, message)
    }

    function loadProfile() {
        loading = true; pageError = ""
        profile    = profileManager.getProfile(matchUserId)  || {}
        traits     = profileManager.getTraits(matchUserId)   || {}

        chatStatus       = chatManager.requestStatus(authManager.currentUserId, matchUserId)
        analyticsWeights = analyticsManager.getTraitWeights(authManager.currentUserId)
        loading = false
    }

    function getNav() {
        if (stackView && stackView.pop) return stackView
        if (typeof mainStackView !== "undefined" && mainStackView) return mainStackView
        return null
    }

    function recordAction(action) {
        matchEngine.recordInteraction(authManager.currentUserId, matchUserId, action)
        var nav = getNav()
        if (nav) nav.pop()
    }

    function requestChat() {
        if (chatStatus === "accepted") { openChat(); return }
        if (chatStatus === "pending") { showToastMsg("Pending", "Waiting for them to accept"); return }
        var rid = chatManager.sendChatRequest(authManager.currentUserId, matchUserId)
        if (rid > 0) {
            chatStatus = "pending"
            showToastMsg("Request sent!", "Waiting for them to accept")
        } else {
            var existing = chatManager.requestStatus(authManager.currentUserId, matchUserId)
            if (existing !== "none") { chatStatus = existing; showToastMsg("Chat", "Request already sent") }
            else showToastMsg("Chat", "Failed to send request")
        }
    }

    function openChat() {
        var rid = chatManager.getRequestId(authManager.currentUserId, matchUserId)
        if (rid <= 0) return
        var nav = getNav()
        if (!nav) return
        nav.push("qrc:/qml/ChatPage.qml", {
            requestId: rid, otherUserId: matchUserId,
            otherUserName: profileDetailPage.displayName || profile.display_name || "Chat",
            stackView: nav
        })
    }
    property string selectedReason: ""

        Dialog {
            id: blockDialog
            title: "Block or Report"
            anchors.centerIn: parent
            width: 320; modal: true

            Column {
                width: parent.width; spacing: 10

                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: "What would you like to do with " + (profileDetailPage.displayName || "this user") + "?"
                    font.pixelSize: 13; color: "#374151"
                }

                Rectangle {
                    width: parent.width; height: 44; radius: 10
                    color: "#FEF2F2"; border.color: "#FECACA"; border.width: 1
                    Text { anchors.centerIn: parent; text: "🚫  Block User"; font.pixelSize: 14; font.weight: Font.DemiBold; color: "#EF4444" }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            blockDialog.close()
                            profileManager.blockUser(authManager.currentUserId, matchUserId)
                            showToastMsg("Blocked", (profileDetailPage.displayName || "User") + " has been blocked")
                            var nav = getNav(); if (nav) nav.pop()
                        }
                    }
                }

                Rectangle {
                    width: parent.width; height: 44; radius: 10
                    color: "#FFF7ED"; border.color: "#FED7AA"; border.width: 1
                    Text { anchors.centerIn: parent; text: "⚠️  Block & Report"; font.pixelSize: 14; font.weight: Font.DemiBold; color: "#EA580C" }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { blockDialog.close(); reportDialog.open() }
                    }
                }

                Rectangle {
                    width: parent.width; height: 44; radius: 10; color: "#F3F4F6"
                    Text { anchors.centerIn: parent; text: "Cancel"; font.pixelSize: 14; color: "#6B7280" }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: blockDialog.close() }
                }
            }
        }

        Dialog {
                id: reportDialog
                title: "Report User"
                anchors.centerIn: parent
                width: 340; modal: true

                Column {
                    width: parent.width; spacing: 8

                    Text {
                        text: "Why are you reporting this user?"
                        font.pixelSize: 13; color: "#374151"; bottomPadding: 4
                    }

                    Repeater {
                        model: [
                            "Fake account",
                            "Abusive behavior",
                            "Very disturbing content",
                            "Not liking this person",
                            "Other (write below)"
                        ]
                        delegate: Rectangle {
                            width: parent.width; height: 38; radius: 8
                            color: profileDetailPage.selectedReason === modelData ? "#FEE2E2" : "#F9FAFB"
                            border.color: profileDetailPage.selectedReason === modelData ? "#EF4444" : "#E5E7EB"
                            border.width: 1
                            Row {
                                anchors { fill: parent; leftMargin: 12 } spacing: 8
                                Text {
                                    text: ["🎭","😡","😨","👎","✏️"][index]
                                    font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    text: modelData; font.pixelSize: 13; color: "#374151"
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: profileDetailPage.selectedReason = modelData
                            }
                        }
                    }

                    // Custom textbox — shown when "Other" is selected
                    Rectangle {
                        width: parent.width
                        height: profileDetailPage.selectedReason === "Other (write below)" ? 80 : 0
                        visible: height > 0
                        radius: 10
                        color: "#F9FAFB"; border.color: "#E5E7EB"; border.width: 1
                        clip: true
                        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                        TextArea {
                            id: customReportText
                            anchors { fill: parent; margins: 8 }
                            placeholderText: "Write your own report here..."
                            background: Item {}
                            wrapMode: TextArea.Wrap
                            font.pixelSize: 13; color: "#374151"
                        }
                    }

                    // Submit button
                    Rectangle {
                        width: parent.width; height: 44; radius: 10
                        opacity: profileDetailPage.selectedReason !== "" ? 1.0 : 0.4
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#EF4444" }
                            GradientStop { position: 1; color: "#F87171" }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: "Submit Report"
                            font.pixelSize: 14; font.weight: Font.DemiBold; color: "#FFF"
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            enabled: profileDetailPage.selectedReason !== ""
                            onClicked: {
                                var finalReason = profileDetailPage.selectedReason
                                var details = (finalReason === "Other (write below)")
                                              ? customReportText.text : ""
                                profileManager.blockUser(authManager.currentUserId, matchUserId)
                                profileManager.reportUser(authManager.currentUserId, matchUserId,
                                                          finalReason, details)
                                reportDialog.close()
                                profileDetailPage.selectedReason = ""
                                customReportText.text = ""
                                showToastMsg("Reported", "User blocked and reported to admin")
                                var nav = getNav(); if (nav) nav.pop()
                            }
                        }
                    }

                    // Cancel
                    Rectangle {
                        width: parent.width; height: 38; radius: 10; color: "#F3F4F6"
                        Text { anchors.centerIn: parent; text: "Cancel"; font.pixelSize: 13; color: "#6B7280" }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                reportDialog.close()
                                profileDetailPage.selectedReason = ""
                                customReportText.text = ""
                            }
                        }
                    }
                }
            }
    Connections {
           target: matchEngine
           function onMatchesRefreshed(userId) {
               if (userId !== authManager.currentUserId) return
               var list = matchEngine.getRankedMatches(authManager.currentUserId, 500)
               for (var i = 0; i < list.length; i++) {
                   if (list[i].match_user_id === matchUserId) {
                       matchScore = list[i].score
                       return
                   }
               }
           }
       }
    Component.onCompleted: loadProfile()
}
