import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: chatRequestsPage
    anchors.fill: parent

    // ── Theme ─────────────────────────────────────────────────────────────
    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false

    color: isDark ? "#120D22" : "#F4F2EF"
    Behavior on color { ColorAnimation { duration: 250 } }

    readonly property color pink:      "#E8375A"
    readonly property color pinkLight: "#FF6B8A"
    readonly property color dark:      isDark ? "#F0EEFF" : "#1C1826"
    readonly property color sub:       isDark ? "#9590A8" : "#8A8499"
    readonly property color surface:   isDark ? "#1E1535" : "#FFFFFF"
    readonly property color border_:   isDark ? "#2E2450" : "#E8E4F0"
    readonly property color green:     "#22C55E"
    readonly property color amber:     "#F59E0B"

    property var  pendingRequests: []
    property var  activeChats:     []
    property bool loading:         true

    // ── Debounce timer: prevents loadData from firing more than once per 500ms ──
    Timer {
        id: reloadDebounce
        interval: 500; repeat: false; running: false
        onTriggered: chatRequestsPage.loadData()
    }
    function scheduleReload() {
        if (!reloadDebounce.running) reloadDebounce.start()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 26
        spacing: 18

        // ── Header ────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            height: 64
            color: "transparent"

            Column {
                spacing: 4
                Text {
                    text: "Messages 💬"
                    font.pixelSize: 26; font.weight: Font.Bold
                    color: dark
                    Behavior on color { ColorAnimation { duration: 250 } }
                }
                Text {
                    text: pendingRequests.length > 0
                          ? pendingRequests.length + " pending · " + activeChats.length + " active"
                          : activeChats.length + " active conversations"
                    font.pixelSize: 13; color: sub
                }
            }
        }

        BusyIndicator { Layout.alignment: Qt.AlignHCenter; running: loading; visible: loading }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            visible: !loading

            ColumnLayout {
                width: chatRequestsPage.width - 52
                spacing: 24

                // ── Pending Requests ──────────────────────────────────────
                Column {
                    width: parent.width
                    spacing: 10
                    visible: pendingRequests.length > 0

                    Row {
                        spacing: 10
                        Rectangle {
                            width: 8; height: 8; radius: 4; color: amber
                            anchors.verticalCenter: parent.verticalCenter
                            SequentialAnimation on opacity {
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.3; duration: 700 }
                                NumberAnimation { to: 1.0; duration: 700 }
                            }
                        }
                        Text {
                            text: "Pending Requests"
                            font.pixelSize: 15; font.weight: Font.DemiBold; color: dark
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Rectangle {
                            width: 22; height: 22; radius: 11
                            color: isDark ? "#40F59E0B" : "#30F59E0B"
                            border.color: amber; border.width: 1
                            anchors.verticalCenter: parent.verticalCenter
                            Text { anchors.centerIn: parent; text: pendingRequests.length; font.pixelSize: 11; font.weight: Font.Bold; color: amber }
                        }
                    }

                    Repeater {
                        model: pendingRequests
                        delegate: Rectangle {
                            width: parent.width
                            height: requestCol.implicitHeight + 24
                            radius: 18; color: surface
                            border.color: isDark ? "#40F59E0B" : "#60F59E0B"; border.width: 1.5
                            Behavior on color { ColorAnimation { duration: 250 } }

                            // Profile loaded once into a plain JS var — no live binding = no re-evaluation
                            property var req:        modelData
                            property var reqProfile: ({})
                            Component.onCompleted: reqProfile = profileManager.getProfile(req.from_user_id || 0)

                            Column {
                                id: requestCol
                                anchors { fill: parent; margins: 16 }
                                spacing: 12

                                Row {
                                    width: parent.width; spacing: 14

                                    Rectangle {
                                        width: 52; height: 52; radius: 26
                                        gradient: Gradient {
                                            GradientStop { position: 0; color: "#F59E0B" }
                                            GradientStop { position: 1; color: "#D97706" }
                                        }
                                        anchors.verticalCenter: parent.verticalCenter
                                        layer.enabled: true; layer.smooth: true
                                        Text {
                                            anchors.centerIn: parent
                                            text: (req.display_name || "?").charAt(0).toUpperCase()
                                            color: "white"; font.pixelSize: 20; font.weight: Font.Bold
                                        }
                                    }

                                    Column {
                                        width: parent.width - 66
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 5

                                        Text {
                                            text: req.display_name || "Someone"
                                            font.pixelSize: 16; font.weight: Font.Bold; color: dark
                                            elide: Text.ElideRight; width: parent.width
                                        }

                                        Flow {
                                            width: parent.width; spacing: 5
                                            Repeater {
                                                model: [
                                                    reqProfile.age    ? reqProfile.age + " yrs"   : "",
                                                    reqProfile.city   ? "📍 " + reqProfile.city   : "",
                                                    reqProfile.gender ? reqProfile.gender          : ""
                                                ].filter(function(x) { return x !== "" })
                                                delegate: Rectangle {
                                                    height: 20; radius: 10; width: chipTxt.width + 14
                                                    color: isDark ? "#30F59E0B" : "#20F59E0B"
                                                    border.color: "#50F59E0B"
                                                    Text { id: chipTxt; anchors.centerIn: parent; text: modelData; font.pixelSize: 10; color: amber }
                                                }
                                            }
                                        }

                                        Text { text: "Wants to connect with you ♥"; font.pixelSize: 11; color: sub }
                                    }
                                }

                                // Bio preview
                                Rectangle {
                                    width: parent.width
                                    height: bioPrev.implicitHeight + 14
                                    visible: reqProfile.bio && reqProfile.bio !== ""
                                    radius: 10
                                    color: isDark ? "#20F59E0B" : "#10F59E0B"
                                    border.color: "#30F59E0B"
                                    Text {
                                        id: bioPrev
                                        anchors { fill: parent; margins: 10 }
                                        text: "\"" + (reqProfile.bio || "") + "\""
                                        font.pixelSize: 12; color: isDark ? "#FFD166" : "#B07010"
                                        wrapMode: Text.WordWrap; maximumLineCount: 2
                                        elide: Text.ElideRight; font.italic: true
                                    }
                                }

                                // Accept / Decline
                                Row {
                                    width: parent.width; spacing: 10
                                    Rectangle {
                                        width: (parent.width - 10) / 2; height: 40; radius: 20; color: green
                                        layer.enabled: true; layer.smooth: true
                                        Row {
                                            anchors.centerIn: parent; spacing: 6
                                            Text { text: "✓"; font.pixelSize: 14; color: "white"; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                                            Text { text: "Accept"; font.pixelSize: 13; font.weight: Font.DemiBold; color: "white"; anchors.verticalCenter: parent.verticalCenter }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: chatRequestsPage.answer(req.id, true) }
                                    }
                                    Rectangle {
                                        width: (parent.width - 10) / 2; height: 40; radius: 20
                                        color: isDark ? "#30FFFFFF" : "#F4F2FC"
                                        border.color: isDark ? "#40EF4444" : "#FFCDD0"; border.width: 1
                                        Row {
                                            anchors.centerIn: parent; spacing: 6
                                            Text { text: "✗"; font.pixelSize: 14; color: "#FF6B6B"; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                                            Text { text: "Decline"; font.pixelSize: 13; font.weight: Font.DemiBold; color: "#FF6B6B"; anchors.verticalCenter: parent.verticalCenter }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: chatRequestsPage.answer(req.id, false) }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── Active Chats ──────────────────────────────────────────
                Column {
                    width: parent.width; spacing: 10

                    Row {
                        spacing: 10
                        Rectangle {
                            width: 8; height: 8; radius: 4; color: green
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "Active Conversations"
                            font.pixelSize: 15; font.weight: Font.DemiBold; color: dark
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Rectangle {
                            width: 22; height: 22; radius: 11
                            color: isDark ? "#4022C55E" : "#2022C55E"
                            border.color: green; border.width: 1
                            visible: activeChats.length > 0
                            anchors.verticalCenter: parent.verticalCenter
                            Text { anchors.centerIn: parent; text: activeChats.length; font.pixelSize: 11; font.weight: Font.Bold; color: green }
                        }
                    }

                    // Empty state
                    Rectangle {
                        width: parent.width; height: 110
                        radius: 18; color: surface; border.color: border_; border.width: 1
                        visible: activeChats.length === 0
                        Behavior on color { ColorAnimation { duration: 250 } }

                        Column {
                            anchors.centerIn: parent; spacing: 8
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "💬"; font.pixelSize: 36 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "No active chats yet"; font.pixelSize: 14; font.weight: Font.DemiBold; color: dark }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Accept a request to start chatting"; font.pixelSize: 12; color: sub }
                        }
                    }

                    Repeater {
                        model: activeChats
                        delegate: Rectangle {
                            width: parent.width; height: 76
                            radius: 18; color: surface
                            border.color: chatHover ? "#60E8375A" : border_; border.width: 1
                            layer.enabled: true; layer.smooth: true
                            property bool chatHover: false
                            Behavior on border.color { ColorAnimation { duration: 150 } }
                            Behavior on color { ColorAnimation { duration: 250 } }

                            property var chat: modelData

                            // Profile and unread loaded once in onCompleted — not as live bindings
                            property string partnerAgeCity: ""
                            property int    unreadCount:    0

                            Component.onCompleted: {
                                var p = profileManager.getProfile(chat.partnerUserId || 0)
                                var age  = p.age  ? p.age  + " yrs" : ""
                                var city = p.city ? p.city          : ""
                                partnerAgeCity = (age && city) ? age + "  ·  " + city : (age || city)

                                try {
                                    unreadCount = chatManager.getUnreadCount(chat.requestId, authManager.currentUserId)
                                } catch(e) { unreadCount = 0 }
                            }

                            Row {
                                anchors { fill: parent; margins: 14 }
                                spacing: 14

                                // Avatar
                                Item {
                                    width: 48; height: 48; anchors.verticalCenter: parent.verticalCenter

                                    Rectangle {
                                        width: 48; height: 48; radius: 24
                                        gradient: Gradient {
                                            GradientStop { position: 0; color: pink }
                                            GradientStop { position: 1; color: pinkLight }
                                        }
                                        layer.enabled: true; layer.smooth: true
                                        Text {
                                            anchors.centerIn: parent
                                            text: (chat.partnerName || "?").charAt(0).toUpperCase()
                                            color: "white"; font.pixelSize: 18; font.weight: Font.Bold
                                        }
                                    }
                                    Rectangle {
                                        width: 12; height: 12; radius: 6
                                        color: green; border.color: surface; border.width: 2
                                        anchors.right: parent.right; anchors.bottom: parent.bottom
                                    }
                                }

                                // Name + info
                                Column {
                                    width: parent.width - 62 - 30 - (unreadCount > 0 ? 30 : 0)
                                    anchors.verticalCenter: parent.verticalCenter; spacing: 4

                                    Text {
                                        text: chat.partnerName || "Chat"
                                        font.pixelSize: 14; font.weight: Font.DemiBold; color: dark
                                        elide: Text.ElideRight; width: parent.width
                                    }
                                    Text {
                                        text: partnerAgeCity
                                        font.pixelSize: 11; color: sub
                                        visible: text.trim() !== ""
                                    }
                                }

                                // Unread badge
                                Rectangle {
                                    width: 24; height: 24; radius: 12; color: pink
                                    visible: unreadCount > 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { anchors.centerIn: parent; text: unreadCount > 9 ? "9+" : unreadCount; font.pixelSize: 10; font.weight: Font.Bold; color: "white" }
                                }

                                Text { text: "›"; font.pixelSize: 24; color: sub; anchors.verticalCenter: parent.verticalCenter }
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor; hoverEnabled: true
                                onEntered: parent.chatHover = true
                                onExited:  parent.chatHover = false
                                onClicked: chatRequestsPage.openChat(chat)
                            }
                        }
                    }
                }
            }
        }
    }

    function loadData() {
        loading = true
        var uid = authManager.currentUserId

        pendingRequests = chatManager.getPendingRequests(uid) || []

        var tempChats = []
        var all = chatManager.getChatRequestsForUser(uid) || []
        for (var j = 0; j < all.length; j++) {
            var r = all[j]
            if (r.status !== "accepted") continue
            var partnerId   = (r.from_user_id === uid) ? r.to_user_id   : r.from_user_id
            var partnerName = (r.from_user_id === uid) ? (r.to_name   || "") : (r.from_name || "")

            if (!partnerName || partnerName === "") {
                var pp = profileManager.getProfile(partnerId)
                partnerName = pp.display_name || "Chat"
            }

            tempChats.push({
                "requestId":     r.id,
                "partnerUserId": partnerId,
                "partnerName":   partnerName
            })
        }
        activeChats = tempChats
        loading = false
    }

    function answer(requestId, accept) {
        chatManager.answerRequest(requestId, accept)
        chatRequestsPage.loadData()
    }

    // Pre-compiled so clicking a chat doesn't re-parse ChatPage.qml each time
    Component {
        id: chatPageComponent
        ChatPage {}
    }

    function openChat(chat) {
        mainStackView.push(chatPageComponent, {
            "requestId":     chat.requestId,
            "otherUserId":   chat.partnerUserId,
            "otherUserName": chat.partnerName
        })
    }

    Component.onCompleted: loadData()

    // Use debounced reload so rapid-fire signals don't pile up
    Connections {
        target: chatManager
        function onChatRequestAnswered(requestId, accepted) { chatRequestsPage.scheduleReload() }
        function onNewMessage(requestId)                    { chatRequestsPage.scheduleReload() }
    }
    Connections {
        target: notifPoller
        function onNewChatRequest(fromUserId, fromName) { chatRequestsPage.scheduleReload() }
    }
}
