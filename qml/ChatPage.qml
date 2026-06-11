import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: chatPage

    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false

    color: isDark ? "#1A1030" : "#F4F2EF"
    Behavior on color { ColorAnimation { duration: 250 } }

    property StackView stackView
    property int    requestId:     -1
    property int    otherUserId:   -1
    property string otherUserName: "Chat"

    readonly property color pink:      "#E8375A"
    readonly property color pinkLight: "#FF6B8A"
    readonly property color dark:      isDark ? "#F0EEFF" : "#1C1826"
    readonly property color sub:       isDark ? "#9590A8" : "#8A8499"
    readonly property color surface:   isDark ? "#2A1F42" : "#FFFFFF"
    readonly property color msgBg:     isDark ? "#2A1F42" : "#ECEAF3"
    readonly property color topBarBg:  isDark ? "#CC1A1030" : "#CCFFFFFF"
    readonly property color inputBg:   isDark ? "#2A1F42" : "#FFFFFF"

    property var  messages:         []
    property bool loading:          true
    property bool rouletteSpinning: false
    property int  currentRequestId: requestId

    // Guards against calls after page is popped and re-entrant loads
    property bool pageActive:      false
    property bool loadBusy:        false

    // Track last seen message id — avoids full model rebuild when nothing changed
    property int  lastKnownMsgId:  -1
    property int  lastKnownCount:  -1
    property double myLat:      0
        property double myLng:      0
        property double theirLat:   0
        property double theirLng:   0
        property double distanceKm: -1

    // Debounce: collapses rapid reload requests (poll + signal) into one call
    Timer {
        id: reloadDebounce
        interval: 120   // wait 120 ms after the last request before actually loading
        repeat:   false
        running:  false
        onTriggered: chatPage.doLoadMessages()
    }

    // Safety valve: if worker never responds within 5 s, release loadBusy so
    // the next poll tick can retry instead of the spinner hanging forever.
    Timer {
        id: loadBusyTimeout
        interval: 5000
        repeat:   false
        running:  false
        onTriggered: {
            if (chatPage.loadBusy) {
                chatPage.loadBusy = false
                chatPage.loading  = false
            }
        }
    }

    function scheduleLoad() {
        if (!pageActive || requestId <= 0) return
        reloadDebounce.restart()
    }

    // ── Roulette connections ────────────────────────────────────────────────
    Connections {
        target: loveRoulette

        function onRouletteMessageReady(reqId, question) {
            if (!chatPage.pageActive) return
            if (reqId !== currentRequestId) return
            rouletteSpinning = false
            rouletteCooldown.restart()
            // Force a fresh load — roulette added a new message
            chatPage.lastKnownMsgId = -1
            chatPage.scheduleLoad()
        }

        function onRouletteFailed(reason) {
            rouletteSpinning = false
            appWindow.showToast("Love Roulette failed", reason)
        }
    }

    Timer {
        id: rouletteCooldown
        interval: 60000; repeat: false; running: false
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── Top bar ────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            height: 66
            color: topBarBg
            border.color: isDark ? "#30FFFFFF" : "#E0E0F0"; border.width: 1

            Row {
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 16
                spacing: 12

                Rectangle {
                    width: 36; height: 36; radius: 18
                    color: isDark ? "#25FFFFFF" : "#F0EEF7"
                    anchors.verticalCenter: parent.verticalCenter
                    Text { anchors.centerIn: parent; text: "←"; font.pixelSize: 18; color: isDark ? "#FFFFFF" : "#1C1826" }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: mainStackView.pop()
                    }
                }

                Rectangle {
                    width: 42; height: 42; radius: 21
                    gradient: Gradient {
                        GradientStop { position: 0; color: pink }
                        GradientStop { position: 1; color: pinkLight }
                    }
                    anchors.verticalCenter: parent.verticalCenter
                    layer.enabled: true; layer.smooth: true
                    Text {
                        anchors.centerIn: parent
                        text: otherUserName.charAt(0).toUpperCase()
                        color: "#FFF"; font.pixelSize: 18; font.weight: Font.Bold
                    }
                    // FIX: Removed hardcoded green "Active now" dot — no real presence system exists
                }

                Column {
                                    anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                    Text { text: otherUserName; font.pixelSize: 16; font.weight: Font.DemiBold; color: isDark ? "white" : "#1C1826" }
                                    Row {
                                        spacing: 4
                                        visible: chatPage.distanceKm >= 0
                                        Text { text: "📍"; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                                        Text {
                                            text: chatPage.distanceKm < 1
                                                  ? Math.round(chatPage.distanceKm * 1000) + " m away"
                                                  : chatPage.distanceKm.toFixed(1) + " km away"
                                            font.pixelSize: 10; color: "#10B981"
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                }

                Item { Layout.fillWidth: true }

                // Location button
                                Rectangle {
                                    width: 38; height: 38; radius: 19
                                    color: isDark ? "#30FFFFFF" : "#F0F4FF"
                                    border.color: "#506366F1"; border.width: 1
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { anchors.centerIn: parent; text: "📍"; font.pixelSize: 16 }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            mainStackView.push("qrc:/qml/LocationMapPage.qml", {
                                                myUserId:      authManager.currentUserId,
                                                otherUserId:   chatPage.otherUserId,
                                                otherUserName: chatPage.otherUserName,
                                                stackView:     mainStackView
                                            })
                                        }
                                    }
                                }

                                Rectangle {
                                    width: 100; height: 34; radius: 17
                                    color: isDark ? "#30FFFFFF" : "#F0EEF7"
                                    border.color: "#50FF6B8A"; border.width: 1
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { anchors.centerIn: parent; text: "Clear chat"; font.pixelSize: 12; color: pinkLight }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: clearDialog.open()
                                    }
                                }
            }
        }

        // ── Proximity notification ─────────────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    height: chatPage.distanceKm >= 0 && chatPage.distanceKm < 5 ? 44 : 0
                    visible: height > 0
                    color: isDark ? "#0A2010" : "#F0FDF4"
                    border.color: "#BBF7D0"; border.width: 1
                    clip: true
                    Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

                    Row {
                        anchors.centerIn: parent; spacing: 10
                        Text { text: "🔥"; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            text: chatPage.distanceKm < 0.5
                                  ? "You're both very close! Maybe grab a coffee? ☕"
                                  : "You're only " + chatPage.distanceKm.toFixed(1) + " km apart! 💕"
                            font.pixelSize: 13; font.weight: Font.Medium; color: "#10B981"
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "→ View map"
                            font.pixelSize: 12; color: "#10B981"; font.underline: true
                            anchors.verticalCenter: parent.verticalCenter
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    mainStackView.push("qrc:/qml/LocationMapPage.qml", {
                                        myUserId:      authManager.currentUserId,
                                        otherUserId:   chatPage.otherUserId,
                                        otherUserName: chatPage.otherUserName,
                                        stackView:     mainStackView
                                    })
                                }
                            }
                        }
                    }
                }

                // ── Messages list ──────────────────────────────────────────────────

        // ── Messages list ──────────────────────────────────────────────────
        ListView {
            id: messageList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            topMargin: 16; bottomMargin: 16
            leftMargin: 20; rightMargin: 20
            model: chatPage.messages

            delegate: Item {

                width: messageList.width - 40
                height: bubbleCol.implicitHeight + 8
                property bool sent: modelData.sender_id === authManager.currentUserId

                Column {
                    id: bubbleCol
                    width: parent.width
                    spacing: 3

                    Item {
                        width: parent.width
                        height: bubbleLoader.item ? bubbleLoader.item.implicitHeight : 0

                        Loader {
                            id: bubbleLoader
                            width: parent.width
                            // sourceComponent: normalBubbleComponent
                            sourceComponent: modelData.message_type === "roulette"
                                             ? rouletteBubbleComponent
                                             : normalBubbleComponent
                        }
                    }

                    Component {
                        id: normalBubbleComponent
                        Item {
                            width: parent.width
                            implicitHeight: bubble.height

                            Rectangle {
                                id: bubble
                                anchors.right: sent ? parent.right : undefined
                                anchors.left:  sent ? undefined    : parent.left
                                width: Math.min(msgText.implicitWidth + 28, parent.width * 0.72)
                                height: msgText.implicitHeight + 22
                                radius: 18
                                color: sent ? "transparent" : msgBg
                                border.color: sent ? "transparent" : (isDark ? "#4A3D72" : "#D0CDE8")
                                border.width: sent ? 0 : 1

                                Rectangle {
                                    anchors.fill: parent; radius: parent.radius; visible: sent
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0; color: pink }
                                        GradientStop { position: 1; color: pinkLight }
                                    }
                                }
                                Rectangle {
                                    width: 14; height: 14
                                    color: sent ? pink : msgBg
                                    anchors.right:  sent ? parent.right : undefined
                                    anchors.left:   sent ? undefined    : parent.left
                                    anchors.bottom: parent.bottom
                                }
                                Text {
                                    id: msgText
                                    anchors.centerIn: parent
                                    width: Math.min(messageList.width * 0.62, implicitWidth)
                                    text: modelData.body || ""
                                    wrapMode: Text.WordWrap; font.pixelSize: 14; lineHeight: 1.4
                                    color: sent ? "#FFFFFF" : dark; z: 1
                                }
                            }
                        }
                    }

                    Component {
                        id: rouletteBubbleComponent
                        Item {
                            width: parent.width
                            implicitHeight: rouletteRect.height

                            Rectangle {
                                id: rouletteRect
                                anchors.left: parent.left
                                radius: 18
                                color: isDark ? "#2D1A4E" : "#F3EEFF"
                                border.color: "#7C3AED"; border.width: 1.5
                                width: Math.min(parent.width * 0.78, rouletteContent.implicitWidth + 32)
                                height: rouletteContent.implicitHeight + 28

                                Column {
                                    id: rouletteContent
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                    spacing: 6

                                    Row {
                                        spacing: 6
                                        Text { text: "🎰"; font.pixelSize: 13 }
                                        Text { text: "Love Roulette"; font.pixelSize: 11; font.weight: Font.DemiBold; color: "#C084FC" }
                                    }
                                    Text {
                                        width: parent.width
                                        text: {
                                            var b = modelData.body || ""
                                            return b.startsWith("[ROULETTE]") ? b.slice(10).trim() : b
                                        }
                                        font.pixelSize: 14; font.italic: true
                                        color: isDark ? "#E9D5FF" : "#5B21B6"
                                        wrapMode: Text.WordWrap; lineHeight: 1.4
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.right: sent ? parent.right : undefined
                        anchors.left:  sent ? undefined    : parent.left
                        anchors.rightMargin: sent ? 4 : 0
                        anchors.leftMargin:  sent ? 0 : 4
                        text: formatTime(modelData.sent_at)
                        font.pixelSize: 10; color: isDark ? "#6B6080" : "#9CA3AF"
                    }
                }
            }


            function scrollToEnd() {
                if (count > 0) positionViewAtEnd()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: loading && messages.length === 0 ? 50 : 0
            color: "transparent"; visible: height > 0
            BusyIndicator { anchors.centerIn: parent; running: parent.visible }
        }

        // ── Input bar ──────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            height: 72
            color: topBarBg
            border.color: isDark ? "#30FFFFFF" : "#E0E0F0"; border.width: 1

            Row {
                anchors.fill: parent
                anchors.leftMargin: 16; anchors.rightMargin: 16
                anchors.topMargin: 12; anchors.bottomMargin: 12
                spacing: 10

                Rectangle {
                                    id: inputBox
                                    width: parent.width - 100
                                    height: Math.min(120, Math.max(44, messageInput.contentHeight + 24))
                                    radius: 18
                                    color: inputBg
                                    border.color: messageInput.activeFocus ? pink : (isDark ? "#4A3D72" : "#D1D5DB")
                                    border.width: messageInput.activeFocus ? 2 : 1
                                    Behavior on border.color { ColorAnimation { duration: 150 } }
                                    Behavior on height { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                                    TextArea {
                                        id: messageInput
                                        anchors.fill: parent
                                        anchors.leftMargin: 14; anchors.rightMargin: 14
                                        anchors.topMargin: 8; anchors.bottomMargin: 8
                                        placeholderText: "Write a message…"
                                        placeholderTextColor: isDark ? "#6B6080" : "#9CA3AF"
                                        color: isDark ? "white" : "#1C1826"
                                        font.pixelSize: 14
                                        background: Item {}
                                        wrapMode: TextArea.Wrap
                                        verticalAlignment: TextEdit.AlignVCenter

                                        Keys.onPressed: function(event) {
                                            if (event.key === Qt.Key_Return && !(event.modifiers & Qt.ShiftModifier)) {
                                                chatPage.sendMessage()
                                                event.accepted = true
                                            }
                                        }
                                    }
                                }

                Rectangle {
                    id: rouletteBtn
                    width: 44; height: 44; radius: 22
                    color: rouletteSpinning ? "#3D1A6E" : (isDark ? "#2D1A4E" : "#F3EEFF")
                    border.color: "#7C3AED"; border.width: 1.5
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: rouletteCooldown.running ? 0.45 : 1.0
                    Behavior on color { ColorAnimation { duration: 200 } }
                    layer.enabled: true; layer.smooth: true

                    Text {
                        anchors.centerIn: parent; text: "🎰"; font.pixelSize: 20
                        RotationAnimation on rotation {
                            running: rouletteSpinning
                            from: 0; to: 360; duration: 1200; loops: Animation.Infinite
                        }
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        enabled: !rouletteSpinning && !rouletteCooldown.running
                        onClicked: {
                            rouletteSpinning = true
                            // FIX: was authManager.currentUserName (capital N) — property is currentUsername
                            loveRoulette.spin(currentRequestId,
                                              authManager.currentUserId,
                                              authManager.currentUsername)
                        }
                    }
                    ToolTip { visible: rouletteCooldown.running; text: "Love Roulette — ready in 60 s"; delay: 400 }
                }

                Rectangle {
                    width: 44; height: 44; radius: 22
                    anchors.verticalCenter: parent.verticalCenter
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: pink }
                        GradientStop { position: 1; color: pinkLight }
                    }
                    layer.enabled: true; layer.smooth: true
                    opacity: messageInput.text.trim() !== "" ? 1.0 : 0.35
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Text { anchors.centerIn: parent; text: "➤"; font.pixelSize: 17; color: "#FFF" }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: chatPage.sendMessage()
                    }
                }
            }
        }
    }

    // ── Clear dialog ────────────────────────────────────────────────────────
    Dialog {
        id: clearDialog
        title: "Clear Chat History"
        anchors.centerIn: parent
        standardButtons: Dialog.Ok | Dialog.Cancel
        Label { text: "This will delete all messages. This cannot be undone."; wrapMode: Text.WordWrap }
        onAccepted: {
            chatManager.clearMessages(chatPage.requestId)
            Qt.callLater(chatPage.loadMessages)
        }
    }

    // ── Poll timer — only runs while page is active and not mid-load ──────────
    Timer {
        id: pollTimer
        interval: 6000
        running: chatPage.pageActive && chatPage.requestId > 0 && !chatPage.loadBusy
        repeat: true
        onTriggered: chatPage.scheduleLoad()
    }

    // ── Functions ──────────────────────────────────────────────────────────
    function formatTime(ts) {
        if (!ts) return ""
        return ts.toString().substring(0, 16).replace("T", " ")
    }

    // Called by the debounce timer — never call directly from signals/timers.
    function doLoadMessages() {

        if (!pageActive || requestId <= 0 || loadBusy) return
        loadBusy = true
        loading  = true

        chatManager.requestMessages(requestId, 100)

        // Safety timeout: if the worker never replies (e.g. app backgrounded),
        // release loadBusy so the next poll can retry rather than hanging forever.
        loadBusyTimeout.restart()
    }

    // Legacy entry-point kept so external callsites still compile.
    function loadMessages() { scheduleLoad() }

        function loadDistance() {
            var myProfile    = profileManager.getProfile(authManager.currentUserId)
            var theirProfile = profileManager.getProfile(otherUserId)
            myLat    = myProfile.latitude    || 0
            myLng    = myProfile.longitude   || 0
            theirLat = theirProfile.latitude  || 0
            theirLng = theirProfile.longitude || 0
            if (myLat !== 0 && theirLat !== 0)
                distanceKm = profileManager.getDistanceKm(myLat, myLng, theirLat, theirLng)
        }

    function sendMessage() {
        var body = messageInput.text.trim()
        if (body === "") return
        if (chatManager.sendMessage(requestId, authManager.currentUserId, body)) {
            messageInput.text = ""
            // Force next load to see the new message even if id tracking is ahead
            lastKnownMsgId = -1
            scheduleLoad()
        }
    }

    // Defer initial load so StackView push animation finishes first
    Component.onCompleted: {
        pageActive = true
        Qt.callLater(scheduleLoad)
        Qt.callLater(loadDistance)
    }

    Component.onDestruction: {
        pageActive     = false
        reloadDebounce.stop()
    }

    Connections {
        target: chatManager
        function onNewMessage(msgRequestId) {
            if (!chatPage.pageActive) return
            if (msgRequestId === chatPage.requestId)
                chatPage.scheduleLoad()
        }
        function onMessagesReady(reqId, result) {

            if (!chatPage.pageActive || reqId !== chatPage.requestId) return

            loadBusyTimeout.stop()   // cancel the safety timeout — reply arrived

            // Determine the latest message id in the result set.
            var latestId    = (result.length > 0) ? (result[result.length - 1]["id"] || -1) : -1
            var countChanged = result.length !== lastKnownCount
            var idChanged    = latestId !== lastKnownMsgId

            if (countChanged || idChanged) {
                // Build a fresh array only when something actually changed.
                var temp = []
                for (var i = 0; i < result.length; i++)
                    temp.push(result[i])

                messages = temp

                lastKnownCount = result.length
                lastKnownMsgId = latestId

                // Scroll AFTER ListView finishes rebuilding delegates

                Qt.callLater(function() {
                    chatManager.markMessagesAsRead(
                        requestId,
                        authManager.currentUserId
                    )
                })
            }

            loading  = false
            loadBusy = false
        }
    }

}
