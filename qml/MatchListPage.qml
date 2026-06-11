import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Item {
    id: matchListPage

    // ── Dark mode ─────────────────────────────────────────────────────────────
    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false

    // ── Palette ───────────────────────────────────────────────────────────────
    readonly property color rose:      "#FF3B6E"
    readonly property color roseDeep: "#C0275A"
    readonly property color rosePale: "#FFE8EF"
    readonly property color peach:    "#FF7043"
    readonly property color gold:     "#FFB830"
    readonly property color lavender: "#B06AC4"
    readonly property color sky:      "#4FC3F7"
    readonly property color green:    "#26D97F"

    // ── Theme-reactive colours ────────────────────────────────────────────────
    readonly property color dark:    isDark ? "#F0EEFF" : "#2D1B2E"
    readonly property color mid:     isDark ? "#C4B0D8" : "#5C3A5F"
    readonly property color sub:     isDark ? "#9590A8" : "#9E7BA8"
    readonly property color surface: isDark ? "#2A1F42" : "#FFFFFF"

    // Background layers
    readonly property color bgTop:    isDark ? "#1A1030" : "#FFE8F0"
    readonly property color bgMid1:   isDark ? "#1E1238" : "#FDD5E5"
    readonly property color bgMid2:   isDark ? "#221440" : "#F5C8E8"
    readonly property color bgBot:    isDark ? "#1A1030" : "#EDD5F5"

    // Header / filter bar
    readonly property color headerBg: isDark ? "#CC1A1030" : "#EEFFFFFF"
    readonly property color filterBg: isDark ? "#BB1E1238" : "#DDFFFFFF"
    readonly property color divider:  isDark ? "#30FFFFFF" : "#20CC4488"

    // Grid card
    readonly property color cardBg:   isDark ? "#2A1F42"   : "#F5FFFFFF"
    readonly property color cardBorder:isDark ? "#40AA88CC" : "#25CC4488"
    readonly property color infoBg:   isDark ? "#221A38"   : "#F0F0F8"
    readonly property color infoBorder:isDark ? "#443366"  : "#E0E0F0"

    // ── State ─────────────────────────────────────────────────────────────────
    property var    allMatches:   []
    property string genderFilter: "All"
    property string viewMode:     "swipe"
    property int    swipeIndex:   0
    property var    swipedIds:    ({})

    // ── Data ──────────────────────────────────────────────────────────────────
    function loadMatches(preserveIndex) {
        var results = matchEngine.getRankedMatches(authManager.currentUserId, 50)
        allMatches = []
        for (var i = 0; i < results.length; i++) {
            var r = results[i]
            allMatches.push({
                match_user_id: r.match_user_id || 0,
                display_name:  r.display_name  || "Unknown",
                age:           r.age           || 0,
                city:          r.city          || "",
                gender:        r.gender        || "",
                bio:           r.bio           || "",
                image_path:    r.image_path    || "",
                score:         r.score         || 0,
                interaction:   r.interaction   || ""
            })
        }
        applyFilter(preserveIndex)
    }

    function applyFilter(preserveIndex) {
        gridModel.clear()
        for (var i = 0; i < allMatches.length; i++) {
            var m = allMatches[i]
            if (genderFilter !== "All" && m.gender !== genderFilter) continue
            gridModel.append(m)
        }
        var prevId = (preserveIndex && swipeIndex < swipeModel.count)
                     ? swipeModel.get(swipeIndex).match_user_id : -1
        swipeModel.clear()
        for (var j = 0; j < allMatches.length; j++) {
            var s = allMatches[j]
            if (swipedIds[s.match_user_id] === true) continue
            if (s.interaction === "like" || s.interaction === "decline") continue
            if (genderFilter !== "All" && s.gender !== genderFilter) continue
            swipeModel.append(s)
        }
        if (!preserveIndex) {
            swipeIndex = 0
        } else {
            if (prevId >= 0) {
                for (var k = 0; k < swipeModel.count; k++) {
                    if (swipeModel.get(k).match_user_id === prevId) { swipeIndex = k; return }
                }
            }
            swipeIndex = Math.min(swipeIndex, Math.max(0, swipeModel.count))
        }
    }

    function doSwipe(action) {
        if (swipeIndex >= swipeModel.count) return
        var mid = swipeModel.get(swipeIndex).match_user_id
        swipedIds[mid] = true
        matchEngine.recordInteraction(authManager.currentUserId, mid, action)

        if (action === "like") {
            var st = chatManager.requestStatus(authManager.currentUserId, mid)
            if (st === "none" || st === "unfollowed" || st === "declined") {
                chatManager.sendChatRequest(authManager.currentUserId, mid)
                appWindow.showToast("Follow request sent ♥", "Waiting for them to accept")
            } else if (st === "pending") {
                appWindow.showToast("Already pending ⏳", "They haven't accepted yet")
            } else if (st === "accepted") {
                appWindow.showToast("Already connected ✓", "You can chat now!")
            }
            heartBurstRoot.restart()
            appWindow.playLike()
        } else {
            appWindow.playNope()
        }

        swipeModel.remove(swipeIndex)
        swipeIndex = Math.min(swipeIndex, swipeModel.count)
        swipeArea.refreshSlots()
    }

    Component.onCompleted: loadMatches(false)

    function imageUrl(path) {
        if (!path || path === "") return ""
        var lower = path.toLowerCase()
        if (lower.endsWith(".webp") || lower.endsWith(".avif") || lower.endsWith(".heic") || lower.endsWith(".heif")) return ""
        return path.startsWith("file:") ? path : "file:///" + path
    }

    function availabilityColor(status) {
        switch(status) {
            case "actively_looking":  return "#26D97F"
            case "going_slow":        return "#FFB830"
            case "healing":           return "#4FC3F7"
            case "deep_connection":   return "#B06AC4"
            default:                  return "#9E7BA8"
        }
    }

    Connections {
        target: matchEngine
        function onMatchesRefreshed(userId) {
            if (userId === authManager.currentUserId) loadMatches(true)
        }
    }

    Connections {
        target: matchEngine
        function onMutualMatchDetected(userId1, userId2) {
            var me = authManager.currentUserId
            if (userId1 === me || userId2 === me) {
                var otherId = (userId1 === me) ? userId2 : userId1
                for (var i = 0; i < swipeModel.count; i++) {
                    if (swipeModel.get(i).match_user_id === otherId) {
                        matchNameLabel.text = swipeModel.get(i).display_name
                        break
                    }
                }
                mutualMatchOverlay.visible = true
                heartBurstRoot.restart()
                if (typeof appWindow.playMatch === "function") appWindow.playMatch()
            }
        }
    }

    // ── Mutual match overlay (theme-neutral — dark overlay always appropriate) ─
    Rectangle {
        id: mutualMatchOverlay
        anchors.fill: parent
        color: "#CC000000"
        visible: false
        z: 100

        Column {
            anchors.centerIn: parent
            spacing: 16

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "💖"
                font.pixelSize: 72
                SequentialAnimation on scale {
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.15; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0;  duration: 600; easing.type: Easing.InOutSine }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "It's a Match!"
                font.pixelSize: 32; font.weight: Font.Bold
                color: "white"
            }

            Text {
                id: matchNameLabel
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 18
                color: "#FFD6E0"
            }

            Rectangle {
                width: 200; height: 48; radius: 24
                color: "#E8375A"
                anchors.horizontalCenter: parent.horizontalCenter
                Text { anchors.centerIn: parent; text: "Send a message"; color: "white"; font.pixelSize: 15; font.weight: Font.DemiBold }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        mutualMatchOverlay.visible = false
                        var otherId = 0
                        for (var i = 0; i < swipeModel.count; i++) {
                            if (swipeModel.get(i).display_name === matchNameLabel.text) {
                                otherId = swipeModel.get(i).match_user_id; break
                            }
                        }
                        if (otherId > 0 && mainStackView) {
                            var rid = chatManager.getRequestId(authManager.currentUserId, otherId)
                            if (rid > 0)
                                mainStackView.push("qrc:/qml/ChatPage.qml",
                                    { "requestId": rid, "otherUserId": otherId,
                                      "otherUserName": matchNameLabel.text })
                        }
                    }
                }
            }

            Rectangle {
                width: 200; height: 48; radius: 24
                color: "transparent"; border.color: "white"; border.width: 1.5
                anchors.horizontalCenter: parent.horizontalCenter
                Text { anchors.centerIn: parent; text: "Keep swiping"; color: "white"; font.pixelSize: 15 }
                MouseArea { anchors.fill: parent; onClicked: mutualMatchOverlay.visible = false }
            }
        }
    }

    // ══════════════════════════════════════════════════════════════════════════
    //  ROOT BACKGROUND — theme-reactive gradient
    // ══════════════════════════════════════════════════════════════════════════
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0;  color: matchListPage.bgTop  }
            GradientStop { position: 0.35; color: matchListPage.bgMid1 }
            GradientStop { position: 0.70; color: matchListPage.bgMid2 }
            GradientStop { position: 1.0;  color: matchListPage.bgBot  }
        }
        Behavior on gradient { }

        // ── Ambient orbs ──────────────────────────────────────────────────────
        Rectangle {
            x: -80; y: -60
            width: 320; height: 320; radius: 160
            gradient: Gradient {
                GradientStop { position: 0; color: matchListPage.isDark ? "#30FF3B6E" : "#40FF3B6E" }
                GradientStop { position: 1; color: "transparent" }
            }
        }
        Rectangle {
            x: parent.width - 180; y: parent.height * 0.3
            width: 260; height: 260; radius: 130
            gradient: Gradient {
                GradientStop { position: 0; color: matchListPage.isDark ? "#25B06AC4" : "#35B06AC4" }
                GradientStop { position: 1; color: "transparent" }
            }
        }
        Rectangle {
            x: parent.width * 0.2; y: parent.height - 200
            width: 300; height: 300; radius: 150
            gradient: Gradient {
                GradientStop { position: 0; color: matchListPage.isDark ? "#25FF7043" : "#30FF7043" }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        // ── Floating ambient hearts ────────────────────────────────────────────
        Repeater {
            model: 12
            delegate: Item {
                id: floatHeart
                property real startX: Math.random() * matchListPage.width
                property real drift:  (Math.random() - 0.5) * 60
                property real dur:    6000 + Math.random() * 8000
                property real sz:     10 + Math.random() * 18
                property real del:    Math.random() * 8000

                x: startX; y: matchListPage.height + sz
                width: sz; height: sz

                Text {
                    text: "♥"
                    font.pixelSize: floatHeart.sz
                    color: Qt.rgba(1, 0.3 + Math.random()*0.4, 0.5, matchListPage.isDark ? 0.12 : 0.25)
                    anchors.centerIn: parent
                }

                SequentialAnimation {
                    running: true; loops: Animation.Infinite
                    PauseAnimation { duration: floatHeart.del }
                    ParallelAnimation {
                        NumberAnimation { target: floatHeart; property: "y"; from: matchListPage.height + floatHeart.sz; to: -floatHeart.sz * 2; duration: floatHeart.dur; easing.type: Easing.InOutSine }
                        NumberAnimation { target: floatHeart; property: "x"; from: floatHeart.startX; to: floatHeart.startX + floatHeart.drift; duration: floatHeart.dur; easing.type: Easing.InOutSine }
                        NumberAnimation { target: floatHeart; property: "opacity"; from: 0; to: 1; duration: floatHeart.dur * 0.15 }
                    }
                    NumberAnimation { target: floatHeart; property: "opacity"; to: 0; duration: 600 }
                }
            }
        }

        // ── Heart burst on LIKE ────────────────────────────────────────────────
        Item {
            id: heartBurstRoot
            anchors.fill: parent
            visible: false

            function restart() {
                visible = true
                burstAnim.restart()
            }

            Repeater {
                id: heartBurstRep
                model: 10
                delegate: Text {
                    id: burstPetal
                    text: "♥"
                    font.pixelSize: 18 + Math.random() * 20
                    color: Qt.rgba(1, 0.2 + Math.random()*0.4, 0.4, 1)
                    x: matchListPage.width/2 - width/2
                    y: matchListPage.height/2 - height/2
                    opacity: 0

                    property real angle: index * 36
                    property real dist:  80 + Math.random() * 120
                    property alias petalAnim: petalAnimObj

                    SequentialAnimation {
                        id: petalAnimObj
                        running: false
                        PauseAnimation { duration: index * 40 }
                        ParallelAnimation {
                            NumberAnimation { target: burstPetal; property: "x"; to: matchListPage.width/2  + Math.cos(burstPetal.angle * Math.PI/180) * burstPetal.dist - burstPetal.width/2;  duration: 700; easing.type: Easing.OutCubic }
                            NumberAnimation { target: burstPetal; property: "y"; to: matchListPage.height/2 + Math.sin(burstPetal.angle * Math.PI/180) * burstPetal.dist - burstPetal.height/2; duration: 700; easing.type: Easing.OutCubic }
                            NumberAnimation { target: burstPetal; property: "opacity"; from: 1; to: 0;   duration: 700 }
                            NumberAnimation { target: burstPetal; property: "scale";   from: 0.5; to: 1.5; duration: 700 }
                        }
                    }
                }
            }

            SequentialAnimation {
                id: burstAnim
                running: false
                ScriptAction { script: {
                    for (var i = 0; i < heartBurstRep.count; i++) {
                        var item = heartBurstRep.itemAt(i)
                        if (item) { item.x = matchListPage.width/2 - item.width/2; item.y = matchListPage.height/2 - item.height/2; item.opacity = 0; item.scale = 0.5 }
                    }
                    for (var j = 0; j < heartBurstRep.count; j++) {
                        var petal = heartBurstRep.itemAt(j)
                        if (petal) petal.petalAnim.restart()
                    }
                }}
                PauseAnimation { duration: 900 }
                ScriptAction { script: heartBurstRoot.visible = false }
            }
        }

        // ══════════════════════════════════════════════════════════════════════
        //  LAYOUT
        // ══════════════════════════════════════════════════════════════════════
        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // ── HEADER ────────────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                height: 68
                color: matchListPage.headerBg
                Behavior on color { ColorAnimation { duration: 250 } }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: matchListPage.divider }

                RowLayout {
                    anchors { fill: parent; leftMargin: 20; rightMargin: 16 }
                    spacing: 10

                    Row {
                        spacing: 10; Layout.alignment: Qt.AlignVCenter
                        Rectangle {
                            width: 38; height: 38; radius: 12
                            gradient: Gradient {
                                orientation: Gradient.Vertical
                                GradientStop { position: 0; color: rose }
                                GradientStop { position: 1; color: peach }
                            }
                            Text { anchors.centerIn: parent; text: "♥"; font.pixelSize: 20; color: "white" }
                        }
                        Column {
                            spacing: 2; anchors.verticalCenter: parent.verticalCenter
                            Text {
                                text: "Discover"
                                font.pixelSize: 20; font.weight: Font.Bold
                                color: matchListPage.dark
                                font.letterSpacing: -0.4
                                Behavior on color { ColorAnimation { duration: 250 } }
                            }
                            Row {
                                spacing: 4
                                Rectangle {
                                    width: 6; height: 6; radius: 3; color: green
                                    anchors.verticalCenter: parent.verticalCenter
                                    SequentialAnimation on scale {
                                        loops: Animation.Infinite
                                        NumberAnimation { to: 1.4; duration: 700; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                                    }
                                }
                                Text {
                                    text: swipeModel.count + " new  ♥  " + gridModel.count + " total"
                                    font.pixelSize: 11; color: matchListPage.sub
                                    Behavior on color { ColorAnimation { duration: 250 } }
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // View toggle
                    Rectangle {
                        width: 78; height: 32; radius: 16
                        color: matchListPage.isDark ? "#25AA6688" : "#18CC4488"
                        border.color: matchListPage.isDark ? "#40AA6688" : "#30CC4488"; border.width: 1.5
                        Behavior on color { ColorAnimation { duration: 250 } }
                        Row {
                            anchors.centerIn: parent; spacing: 2
                            Repeater {
                                model: [{ t: "🃏", m: "swipe" }, { t: "⊞", m: "grid" }]
                                delegate: Rectangle {
                                    width: 32; height: 24; radius: 12
                                    color: viewMode === modelData.m ? rose : "transparent"
                                    Behavior on color { ColorAnimation { duration: 180 } }
                                    Text { anchors.centerIn: parent; text: modelData.t; font.pixelSize: 13; color: viewMode === modelData.m ? "white" : matchListPage.mid }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: viewMode = modelData.m }
                                }
                            }
                        }
                    }

                    // Refresh
                    Rectangle {
                        width: 34; height: 34; radius: 17
                        color: matchListPage.isDark ? "#25FF3B6E" : "#20FF3B6E"
                        border.color: matchListPage.isDark ? "#40FF3B6E" : "#30FF3B6E"; border.width: 1.5
                        Text { anchors.centerIn: parent; text: "↻"; font.pixelSize: 16; color: rose }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: matchEngine.refreshMatches(authManager.currentUserId)
                        }
                    }
                }
            }

            // ── FILTER BAR ────────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                height: 50
                color: matchListPage.filterBg
                Behavior on color { ColorAnimation { duration: 250 } }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: matchListPage.divider }

                ScrollView {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14; topMargin: 10; bottomMargin: 10 }
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical.policy:   ScrollBar.AlwaysOff
                    clip: true

                    Row {
                        spacing: 7
                        Repeater {
                            model: [
                                { key: "All",        label: "All",        icon: "♥" },
                                { key: "Male",       label: "Men",        icon: "♂" },
                                { key: "Female",     label: "Women",      icon: "♀" },
                                { key: "Non-binary", label: "Non-binary", icon: "⚧" },
                                { key: "Other",      label: "Other",      icon: "✦" }
                            ]
                            delegate: Rectangle {
                                property bool active: genderFilter === modelData.key
                                height: 30; width: chipRow.implicitWidth + 22; radius: 15
                                color: active ? rose : (matchListPage.isDark ? "#25AA6688" : "#18CC4488")
                                border.color: active ? rose : (matchListPage.isDark ? "#45AA6688" : "#35CC4488")
                                border.width: 1.5
                                Behavior on color { ColorAnimation { duration: 160 } }
                                Row {
                                    id: chipRow; anchors.centerIn: parent; spacing: 4
                                    Text { text: modelData.icon; font.pixelSize: 11; color: active ? "white" : matchListPage.mid }
                                    Text { text: modelData.label; font.pixelSize: 11; font.weight: active ? Font.DemiBold : Font.Normal; color: active ? "white" : matchListPage.mid }
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { genderFilter = modelData.key; applyFilter(false) }
                                }
                            }
                        }
                    }
                }
            }

            // ── CONTENT ───────────────────────────────────────────────────────
            Item {
                Layout.fillWidth:  true
                Layout.fillHeight: true

                // ── Empty swipe state ──────────────────────────────────────────
                Column {
                    anchors.centerIn: parent; spacing: 16
                    visible: swipeModel.count === 0 && viewMode === "swipe"
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter; text: "💔"; font.pixelSize: 54
                        SequentialAnimation on rotation {
                            loops: Animation.Infinite
                            NumberAnimation { to: -15; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { to:  15; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { to:   0; duration: 300 }
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: genderFilter !== "All" ? "No " + genderFilter + " matches" : "No new matches"
                        font.pixelSize: 20; font.weight: Font.Bold; color: matchListPage.dark
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Try a different filter or refresh"
                        font.pixelSize: 13; color: matchListPage.sub
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 140; height: 42; radius: 21
                        gradient: Gradient { orientation: Gradient.Vertical
                            GradientStop { position: 0; color: rose } GradientStop { position: 1; color: peach } }
                        Text { anchors.centerIn: parent; text: "Refresh ↻"; font.pixelSize: 13; font.weight: Font.DemiBold; color: "white" }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { swipedIds = ({}); matchEngine.refreshMatches(authManager.currentUserId) } }
                    }
                }

                // ════════════════════════════════════════════════════════════
                //  SWIPE VIEW
                // ════════════════════════════════════════════════════════════
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    visible: viewMode === "swipe" && swipeModel.count > 0

                    Item {
                        id: swipeArea
                        Layout.fillWidth:  true
                        Layout.fillHeight: true

                        function refreshSlots() {
                            var si = swipeIndex; var cnt = swipeModel.count
                            for (var s = 0; s < 3; s++) {
                                var slot = cardSlots.itemAt(s)
                                if (!slot) continue
                                slot.stackPos = s
                                var di = si + (2 - s)
                                slot.cardData = (di < cnt) ? swipeModel.get(di) : null
                            }
                        }
                        onVisibleChanged:      if (visible) refreshSlots()
                        Component.onCompleted: refreshSlots()
                        Connections { target: matchListPage; function onSwipeIndexChanged() { swipeArea.refreshSlots() } }

                        Column {
                            anchors.centerIn: parent; spacing: 18
                            visible: swipeModel.count === 0
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter; text: "🎉"; font.pixelSize: 54
                                SequentialAnimation on scale { loops: Animation.Infinite
                                    NumberAnimation { to: 1.12; duration: 600; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1.0;  duration: 600; easing.type: Easing.InOutSine } }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "You've seen everyone!"
                                font.pixelSize: 20; font.weight: Font.Bold; color: matchListPage.dark
                                Behavior on color { ColorAnimation { duration: 250 } }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Check back later for new matches"
                                font.pixelSize: 13; color: matchListPage.sub
                                Behavior on color { ColorAnimation { duration: 250 } }
                            }
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 150; height: 44; radius: 22
                                gradient: Gradient { orientation: Gradient.Vertical
                                    GradientStop { position: 0; color: rose } GradientStop { position: 1; color: peach } }
                                Text { anchors.centerIn: parent; text: "Refresh ↻"; font.pixelSize: 13; font.weight: Font.DemiBold; color: "white" }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { matchListPage.swipedIds = ({}); matchEngine.refreshMatches(authManager.currentUserId) } }
                            }
                        }

                        // ── 3 fixed card slots ─────────────────────────────────
                        Repeater {
                            id: cardSlots; model: 3

                            delegate: Item {
                                id: cardSlot
                                property int  stackPos:   index
                                property var  cardData:   null
                                property real cardX:      0
                                property real cardY:      0
                                property bool isDragging: false

                                anchors.centerIn: parent
                                width:  Math.min(350, swipeArea.width  - 44)
                                height: Math.min(470, swipeArea.height - 20)

                                visible: cardData !== null
                                z: stackPos

                                property real behindScale:   stackPos === 2 ? 1.0 : stackPos === 1 ? 0.93 : 0.86
                                property real behindOffsetY: stackPos === 2 ? 0   : stackPos === 1 ? 16   : 30
                                property real behindOpacity: stackPos === 2 ? 1.0 : stackPos === 1 ? 0.80 : 0.55

                                scale:   behindScale
                                opacity: behindOpacity
                                Behavior on scale   { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                Behavior on opacity { NumberAnimation { duration: 280 } }

                                Rectangle {
                                    id: cardRect
                                    width: parent.width; height: parent.height
                                    radius: 28; clip: false
                                    color: "transparent"
                                    layer.enabled: true; layer.smooth: true

                                    x: stackPos === 2 ? cardSlot.cardX : 0
                                    y: stackPos === 2 ? cardSlot.cardY * 0.18 : cardSlot.behindOffsetY

                                    Behavior on x { enabled: !cardSlot.isDragging; NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                                    Behavior on y { enabled: !cardSlot.isDragging; NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }

                                    transform: Rotation {
                                        origin.x: cardRect.width / 2
                                        origin.y: cardRect.height * 1.6
                                        angle: stackPos === 2 ? (cardSlot.cardX / 20) : 0
                                    }

                                    // Card gradient bg — unchanged (always on top of dark scrim)
                                    Rectangle {
                                        anchors.fill: parent; radius: cardRect.radius
                                        gradient: Gradient {
                                            orientation: Gradient.Vertical
                                            GradientStop { position: 0.0; color: { var sc = cardSlot.cardData ? (cardSlot.cardData.score||0) : 0; return sc>0.8 ? "#B2EFD8" : sc>0.6 ? "#FFE0B2" : "#F8BBD9" } }
                                            GradientStop { position: 1.0; color: { var sc2 = cardSlot.cardData ? (cardSlot.cardData.score||0) : 0; return sc2>0.8 ? "#DCEDC8" : sc2>0.6 ? "#FFE0B2" : "#EDD5F5" } }
                                        }
                                    }

                                    Rectangle {
                                        anchors.fill: parent; radius: cardRect.radius
                                        gradient: Gradient {
                                            orientation: Gradient.Vertical
                                            GradientStop { position: 0.0; color: "#30FFFFFF" }
                                            GradientStop { position: 0.5; color: "transparent" }
                                            GradientStop { position: 1.0; color: "#12FFFFFF" }
                                        }
                                    }

                                    Rectangle {
                                        anchors.fill: parent; radius: cardRect.radius
                                        color: "transparent"; layer.enabled: true; layer.smooth: true; clip: true
                                        Image {
                                            id: profileImg; anchors.fill: parent
                                            source: matchListPage.imageUrl(cardSlot.cardData ? cardSlot.cardData.image_path : "")
                                            fillMode: Image.PreserveAspectCrop
                                            visible: status === Image.Ready
                                            opacity: 0
                                            onStatusChanged: if (status === Image.Ready) fadeIn.start()
                                            NumberAnimation on opacity { id: fadeIn; to: 1; duration: 500; easing.type: Easing.OutCubic }
                                        }
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: cardSlot.cardData ? (cardSlot.cardData.display_name || "?").charAt(0).toUpperCase() : "?"
                                        font.pixelSize: 110; font.weight: Font.Black; color: "#22FFFFFF"
                                        visible: profileImg.status !== Image.Ready
                                    }

                                    Rectangle {
                                        anchors.bottom: parent.bottom
                                        width: parent.width; height: parent.height * 0.60; radius: cardRect.radius
                                        gradient: Gradient {
                                            GradientStop { position: 0.00; color: "transparent" }
                                            GradientStop { position: 0.35; color: "#882D1B2E"  }
                                            GradientStop { position: 1.00; color: "#F52D1B2E"  }
                                        }
                                    }

                                    Rectangle {
                                        anchors { top: parent.top; right: parent.right; topMargin: 16; rightMargin: 16 }
                                        height: 30; width: scoreLbl.implicitWidth + 18; radius: 15
                                        gradient: Gradient {
                                            orientation: Gradient.Vertical
                                            GradientStop { position: 0; color: { var sc = cardSlot.cardData ? (cardSlot.cardData.score||0) : 0; return sc>0.8 ? "#10B981" : sc>0.6 ? "#F59E0B" : rose } }
                                            GradientStop { position: 1; color: { var sc2 = cardSlot.cardData ? (cardSlot.cardData.score||0) : 0; return sc2>0.8 ? "#059669" : sc2>0.6 ? "#D97706" : roseDeep } }
                                        }
                                        Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border.color: "#40FFFFFF"; border.width: 1 }
                                        Text { id: scoreLbl; anchors.centerIn: parent; text: cardSlot.cardData ? Math.round((cardSlot.cardData.score||0)*100) + (profileManager.getMatchMode(authManager.currentUserId) === "opposite" ? "% ⚡" : "% ♥") : ""; font.pixelSize: 11; font.weight: Font.Bold; color: "white" }
                                    }

                                    Item {
                                        anchors { top: parent.top; left: parent.left; topMargin: 24; leftMargin: 20 }
                                        opacity: stackPos === 2 ? Math.max(0, Math.min(1, cardSlot.cardX / 60)) : 0
                                        Behavior on opacity { NumberAnimation { duration: 50 } }
                                        rotation: -22
                                        Rectangle {
                                            width: likeStamp.implicitWidth + 26; height: 40; radius: 20
                                            color: "#CC22C55E"; border.color: "#9922C55E"; border.width: 2
                                            Row { anchors.centerIn: parent; spacing: 4
                                                Text { text: "♥"; font.pixelSize: 13; color: "white"; anchors.verticalCenter: parent.verticalCenter }
                                                Text { id: likeStamp; text: "LIKE"; font.pixelSize: 14; font.weight: Font.Black; color: "white"; font.letterSpacing: 2 }
                                            }
                                        }
                                    }

                                    Item {
                                        anchors { top: parent.top; right: parent.right; topMargin: 24; rightMargin: 20 }
                                        opacity: stackPos === 2 ? Math.max(0, Math.min(1, -cardSlot.cardX / 60)) : 0
                                        Behavior on opacity { NumberAnimation { duration: 50 } }
                                        rotation: 22
                                        Rectangle {
                                            width: nopeStamp.implicitWidth + 26; height: 40; radius: 20
                                            color: "#CCE8305A"; border.color: "#99E8305A"; border.width: 2
                                            Row { anchors.centerIn: parent; spacing: 4
                                                Text { text: "✕"; font.pixelSize: 12; color: "white"; anchors.verticalCenter: parent.verticalCenter }
                                                Text { id: nopeStamp; text: "NOPE"; font.pixelSize: 14; font.weight: Font.Black; color: "white"; font.letterSpacing: 2 }
                                            }
                                        }
                                    }

                                    Column {
                                        anchors { bottom: parent.bottom; left: parent.left; right: parent.right; bottomMargin: 18; leftMargin: 20; rightMargin: 20 }
                                        spacing: 7

                                        Row {
                                            spacing: 10
                                            Text { text: cardSlot.cardData ? (cardSlot.cardData.display_name || "Unknown") : ""; font.pixelSize: 28; font.weight: Font.Bold; color: "white"; anchors.verticalCenter: parent.verticalCenter }
                                            Rectangle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                height: 28; width: ageLbl.implicitWidth + 16; radius: 14; color: "#40FFFFFF"
                                                visible: cardSlot.cardData && cardSlot.cardData.age > 0
                                                Text { id: ageLbl; anchors.centerIn: parent; text: cardSlot.cardData ? (cardSlot.cardData.age || "") : ""; font.pixelSize: 14; color: "white"; font.weight: Font.Medium }
                                            }
                                        }

                                        Row {
                                            spacing: 5; visible: cardSlot.cardData && (cardSlot.cardData.city || "") !== ""
                                            Text { text: "📍"; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                            Text { text: cardSlot.cardData ? (cardSlot.cardData.city || "") : ""; font.pixelSize: 13; color: "#DDFFFFFF" }
                                        }

                                        Text {
                                            width: parent.width
                                            text: cardSlot.cardData ? (cardSlot.cardData.bio || "") : ""
                                            font.pixelSize: 13; color: "#AAFFFFFF"
                                            wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                                            visible: cardSlot.cardData && (cardSlot.cardData.bio || "") !== ""
                                        }

                                        Row {
                                            spacing: 8
                                            Rectangle {
                                                visible: cardSlot.cardData && (cardSlot.cardData.gender || "") !== ""
                                                height: 24; width: genderChip.implicitWidth + 16; radius: 12; color: "#35FFFFFF"
                                                Text { id: genderChip; anchors.centerIn: parent; text: cardSlot.cardData ? (cardSlot.cardData.gender || "") : ""; font.pixelSize: 10; color: "#EEFFFFFF" }
                                            }
                                            Rectangle {
                                                height: 24; width: tapHintLbl.implicitWidth + 16; radius: 12; color: "#28FFFFFF"
                                                visible: stackPos === 2
                                                Row { anchors.centerIn: parent; spacing: 4
                                                    Text { text: "♥"; font.pixelSize: 10; color: "#EEFFFFFF" }
                                                    Text { id: tapHintLbl; text: "Tap to view"; font.pixelSize: 10; color: "#EEFFFFFF" }
                                                }
                                            }
                                        }

                                        Rectangle {
                                            property string avail: profileManager.getAvailabilityStatus(cardSlot.cardData ? cardSlot.cardData.match_user_id : 0)
                                            width: 10; height: 10; radius: 5
                                            color: matchListPage.availabilityColor(avail)
                                            visible: cardSlot.cardData !== null
                                            SequentialAnimation on scale {
                                                loops: Animation.Infinite
                                                NumberAnimation { to: 1.3; duration: 800; easing.type: Easing.InOutSine }
                                                NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutSine }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: stackPos === 2
                                        cursorShape: Qt.OpenHandCursor
                                        property real startX: 0; property real startY: 0
                                        property bool wasDrag: false

                                        Timer {
                                            id: flyTimer
                                            property string swipeAction: "decline"
                                            interval: 360; repeat: false
                                            onTriggered: {
                                                cardSlot.isDragging = true
                                                cardSlot.cardX = 0; cardSlot.cardY = 0
                                                cardSlot.isDragging = false
                                                matchListPage.doSwipe(swipeAction)
                                            }
                                        }

                                        onPressed: {
                                            cursorShape = Qt.ClosedHandCursor
                                            startX = mouseX; startY = mouseY
                                            cardSlot.isDragging = true; wasDrag = false
                                        }
                                        onPositionChanged: {
                                            if (!pressed) return
                                            var dx = mouseX - startX; var dy = mouseY - startY
                                            if (Math.abs(dx) > 5 || Math.abs(dy) > 5) wasDrag = true
                                            cardSlot.cardX = dx; cardSlot.cardY = dy
                                        }
                                        onReleased: {
                                            cursorShape = Qt.OpenHandCursor
                                            var thr = cardSlot.width * 0.28
                                            if (cardSlot.cardX > thr) {
                                                cardSlot.isDragging = false
                                                cardSlot.cardX = cardSlot.width * 1.8; cardSlot.cardY = 0
                                                flyTimer.swipeAction = "like"; flyTimer.start()
                                            } else if (cardSlot.cardX < -thr) {
                                                cardSlot.isDragging = false
                                                cardSlot.cardX = -cardSlot.width * 1.8; cardSlot.cardY = 0
                                                flyTimer.swipeAction = "decline"; flyTimer.start()
                                            } else {
                                                cardSlot.isDragging = false
                                                cardSlot.cardX = 0; cardSlot.cardY = 0
                                                if (!wasDrag && cardSlot.cardData && mainStackView) {
                                                    mainStackView.push("qrc:/qml/ProfileDetailPage.qml", {
                                                        "stackView":     mainStackView,
                                                        "matchUserId":   cardSlot.cardData.match_user_id,
                                                        "matchScore":    cardSlot.cardData.score,
                                                        "displayName":   cardSlot.cardData.display_name,
                                                        "profileAge":    cardSlot.cardData.age,
                                                        "profileCity":   cardSlot.cardData.city,
                                                        "profileGender": cardSlot.cardData.gender
                                                    })
                                                }
                                            }
                                        }
                                    }
                                } // cardRect
                            } // cardSlot delegate
                        } // cardSlots Repeater
                    } // swipeArea

                    // ── ACTION BUTTONS ────────────────────────────────────────
                    Rectangle {
                        Layout.fillWidth: true
                        height: 100
                        color: "transparent"
                        visible: swipeModel.count > 0

                        Row {
                            anchors.centerIn: parent
                            spacing: 16

                            Column {
                                spacing: 5; anchors.verticalCenter: parent.verticalCenter
                                Rectangle {
                                    width: 60; height: 60; radius: 30
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    color: matchListPage.isDark ? "#2A1F42" : "#F8F8FF"
                                    border.color: matchListPage.isDark ? "#553344" : "#FFCCCC"; border.width: 1.5
                                    Behavior on color { ColorAnimation { duration: 250 } }
                                    Rectangle { anchors.centerIn: parent; width: 74; height: 74; radius: 37; color: "transparent"; border.color: "#15FF6B6B"; border.width: 3 }
                                    Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 24; color: "#FF6B6B"; font.weight: Font.Bold }
                                    scale: passArea.containsMouse ? 1.12 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                                    MouseArea { id: passArea; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; hoverEnabled: true; onClicked: matchListPage.doSwipe("decline") }
                                }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Pass"; font.pixelSize: 10; color: matchListPage.sub }
                            }

                            Column {
                                spacing: 5; anchors.verticalCenter: parent.verticalCenter
                                Rectangle {
                                    width: 48; height: 48; radius: 24
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    color: matchListPage.isDark ? "#2A2010" : "#FFFBEB"
                                    border.color: matchListPage.isDark ? "#665522" : "#FDE68A"; border.width: 1.5
                                    Behavior on color { ColorAnimation { duration: 250 } }
                                    Text { anchors.centerIn: parent; text: "↩"; font.pixelSize: 20; color: "#D97706" }
                                    scale: undoArea.containsMouse ? 1.12 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                                    MouseArea { id: undoArea; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; hoverEnabled: true; onClicked: appWindow.showToast("Undo", "Coming soon!") }
                                }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Undo"; font.pixelSize: 10; color: matchListPage.sub }
                            }

                            Column {
                                spacing: 5; anchors.verticalCenter: parent.verticalCenter
                                Rectangle {
                                    width: 48; height: 48; radius: 24
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    color: matchListPage.isDark ? "#1E1530" : "#F3EEFF"
                                    border.color: matchListPage.isDark ? "#554488" : "#DDD6FE"; border.width: 1.5
                                    Behavior on color { ColorAnimation { duration: 250 } }
                                    Text { anchors.centerIn: parent; text: "⭐"; font.pixelSize: 20 }
                                    scale: superArea.containsMouse ? 1.12 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                                    MouseArea {
                                        id: superArea; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; hoverEnabled: true
                                        onClicked: {
                                            if (swipeIndex < swipeModel.count) {
                                                chatManager.sendChatRequest(authManager.currentUserId, swipeModel.get(swipeIndex).match_user_id)
                                                matchListPage.doSwipe("like")
                                                appWindow.showToast("Super Like! ⭐", "Chat request sent ♥")
                                            }
                                        }
                                    }
                                }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Super"; font.pixelSize: 10; color: matchListPage.sub }
                            }

                            Column {
                                spacing: 5; anchors.verticalCenter: parent.verticalCenter
                                Rectangle {
                                    width: 60; height: 60; radius: 30
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    gradient: Gradient { orientation: Gradient.Vertical
                                        GradientStop { position: 0; color: "#FF3B6E" }
                                        GradientStop { position: 1; color: "#FF7043" }
                                    }
                                    Rectangle {
                                        anchors.centerIn: parent; width: 74; height: 74; radius: 37
                                        color: "transparent"; border.color: "#40FF3B6E"; border.width: 3
                                        SequentialAnimation on opacity { loops: Animation.Infinite
                                            NumberAnimation { to: 0.3; duration: 900 }
                                            NumberAnimation { to: 1.0; duration: 900 } }
                                    }
                                    Text { anchors.centerIn: parent; text: "♥"; font.pixelSize: 28; color: "white" }
                                    scale: likeArea.containsMouse ? 1.12 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                                    MouseArea { id: likeArea; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; hoverEnabled: true; onClicked: matchListPage.doSwipe("like") }
                                }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Like"; font.pixelSize: 10; color: "#FF3B6E"; font.weight: Font.DemiBold }
                            }
                        }
                    }
                } // swipe ColumnLayout

                // ════════════════════════════════════════════════════════════
                //  GRID VIEW
                // ════════════════════════════════════════════════════════════
                ScrollView {
                    anchors.fill: parent; anchors.margins: 12
                    visible: viewMode === "grid" && gridModel.count > 0
                    clip: true

                    GridView {
                        id: matchGrid
                        width: parent.width
                        cellWidth:  Math.floor(width / Math.max(1, Math.floor(width / 240)))
                        cellHeight: 310
                        model: gridModel

                        add: Transition {
                            NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 350 }
                            NumberAnimation { properties: "scale";   from: 0.85; to: 1; duration: 350; easing.type: Easing.OutBack }
                        }

                        delegate: Item {
                            width: matchGrid.cellWidth; height: 302

                            property bool followRequested: {
                                if (model.match_user_id <= 0) return false
                                var s = chatManager.requestStatus(authManager.currentUserId, model.match_user_id)
                                return s === "pending" || s === "accepted"
                            }
                            property bool isLiked: model.interaction === "like"

                            Rectangle {
                                anchors.fill: parent; anchors.margins: 6
                                radius: 22
                                color: matchListPage.cardBg
                                border.color: matchListPage.cardBorder; border.width: 1.5
                                Behavior on color { ColorAnimation { duration: 250 } }

                                property bool hovered: cardH.containsMouse
                                scale: hovered ? 1.025 : 1.0
                                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                                Rectangle {
                                    anchors.fill: parent; radius: parent.radius
                                    color: "transparent"
                                    border.color: parent.hovered ? "#50FF3B6E" : "transparent"
                                    border.width: 2
                                    Behavior on border.color { ColorAnimation { duration: 200 } }
                                }

                                Column {
                                    anchors.fill: parent; spacing: 0

                                    // Photo block
                                    Rectangle {
                                        width: parent.width; height: 172; radius: 22; clip: true
                                        gradient: Gradient {
                                            orientation: Gradient.Vertical
                                            GradientStop { position: 0; color: { var sc = model.score||0; return sc>0.8 ? "#B2EFD8" : sc>0.6 ? "#FFE0B2" : "#F8BBD9" } }
                                            GradientStop { position: 1; color: "#EDD5F5" }
                                        }

                                        Image {
                                            anchors.fill: parent
                                            source: matchListPage.imageUrl(model.image_path)
                                            fillMode: Image.PreserveAspectCrop
                                            visible: source !== "" && status === Image.Ready
                                        }

                                        Rectangle {
                                            property string avail: profileManager.getAvailabilityStatus(model.match_user_id)
                                            anchors { top: parent.top; left: parent.left; margins: 9 }
                                            width: 10; height: 10; radius: 5
                                            color: matchListPage.availabilityColor(avail)
                                            border.color: "white"; border.width: 1.5
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: (model.display_name || "?").charAt(0).toUpperCase()
                                            font.pixelSize: 58; font.weight: Font.Black; color: "#25FFFFFF"
                                            visible: !model.image_path || model.image_path === ""
                                        }

                                        Rectangle {
                                            anchors.bottom: parent.bottom
                                            width: parent.width; height: 70
                                            gradient: Gradient {
                                                GradientStop { position: 0; color: "transparent" }
                                                GradientStop { position: 1; color: matchListPage.isDark ? "#992A1F42" : "#882D1B2E" }
                                            }
                                        }

                                        Rectangle {
                                            anchors { top: parent.top; right: parent.right; margins: 9 }
                                            height: 22; width: gPill.implicitWidth + 12; radius: 11
                                            gradient: Gradient {
                                                orientation: Gradient.Vertical
                                                GradientStop { position: 0; color: { var sc = model.score||0; return sc>0.8 ? "#10B981" : sc>0.6 ? "#F59E0B" : rose } }
                                                GradientStop { position: 1; color: { var sc2 = model.score||0; return sc2>0.8 ? "#059669" : sc2>0.6 ? "#D97706" : roseDeep } }
                                            }
                                            Text { id: gPill; anchors.centerIn: parent; text: Math.round((model.score||0)*100) + (profileManager.getMatchMode(authManager.currentUserId) === "opposite" ? "% ⚡" : "% ♥"); font.pixelSize: 10; font.weight: Font.Bold; color: "white" }
                                        }

                                        MouseArea {
                                            id: cardH; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (!mainStackView) return
                                                mainStackView.push("qrc:/qml/ProfileDetailPage.qml", {
                                                    "stackView":     mainStackView,
                                                    "matchUserId":   model.match_user_id,
                                                    "matchScore":    model.score,
                                                    "displayName":   model.display_name,
                                                    "profileAge":    model.age,
                                                    "profileCity":   model.city,
                                                    "profileGender": model.gender
                                                })
                                            }
                                        }
                                    } // photo Rectangle

                                    // Info block
                                    Column {
                                        width: parent.width; spacing: 1
                                        topPadding: 10; leftPadding: 13; rightPadding: 13

                                        Text {
                                            text: model.display_name||"Unknown"
                                            font.pixelSize: 14; font.weight: Font.Bold
                                            color: matchListPage.dark
                                            elide: Text.ElideRight; width: parent.width - 26
                                            Behavior on color { ColorAnimation { duration: 250 } }
                                        }
                                        Text {
                                            text: {
                                                var p = []
                                                if (model.age > 0) p.push(model.age + " yrs")
                                                if (model.city) p.push(model.city)
                                                return p.join("  ·  ")
                                            }
                                            font.pixelSize: 11; color: matchListPage.sub
                                            Behavior on color { ColorAnimation { duration: 250 } }
                                        }
                                    }

                                    // Action row
                                    Row {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        spacing: 7; topPadding: 8; bottomPadding: 8

                                        Rectangle {
                                            width: 80; height: 30; radius: 15
                                            color: followRequested ? (matchListPage.isDark ? "#1E1A30" : "#F5F5FF") : rose
                                            border.color: followRequested ? (matchListPage.isDark ? "#554488" : "#DDD") : rose
                                            Behavior on color { ColorAnimation { duration: 150 } }
                                            Text {
                                                anchors.centerIn: parent
                                                text: followRequested ? "Following ✓" : "+ Follow"
                                                font.pixelSize: 11; font.weight: Font.DemiBold
                                                color: followRequested ? matchListPage.mid : "white"
                                                Behavior on color { ColorAnimation { duration: 150 } }
                                            }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (!followRequested) {
                                                        if (chatManager.sendChatRequest(authManager.currentUserId, model.match_user_id) > 0) followRequested = true
                                                    } else {
                                                        if (chatManager.unfollowUser(authManager.currentUserId, model.match_user_id)) followRequested = false
                                                    }
                                                }
                                            }
                                        }

                                        Rectangle {
                                            width: 30; height: 30; radius: 15
                                            color: matchListPage.infoBg
                                            border.color: matchListPage.infoBorder; border.width: 1
                                            Behavior on color { ColorAnimation { duration: 250 } }
                                            Text { anchors.centerIn: parent; text: "💬"; font.pixelSize: 14 }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    var st = chatManager.requestStatus(authManager.currentUserId, model.match_user_id)
                                                    if (st === "accepted") {
                                                        var rid = chatManager.getRequestId(authManager.currentUserId, model.match_user_id)
                                                        if (rid > 0) mainStackView.push("qrc:/qml/ChatPage.qml", { "requestId": rid, "otherUserId": model.match_user_id, "otherUserName": model.display_name })
                                                    } else {
                                                        appWindow.showToast(st === "pending" ? "Pending" : "Not connected", st === "pending" ? "Wait for them to accept" : "Follow first ♥")
                                                    }
                                                }
                                            }
                                        }

                                        Rectangle {
                                            width: 30; height: 30; radius: 15
                                            color: isLiked ? (matchListPage.isDark ? "#3D1520" : "#FFE8EF")
                                                           : matchListPage.infoBg
                                            border.color: isLiked ? rose : matchListPage.infoBorder; border.width: 1
                                            Behavior on color { ColorAnimation { duration: 150 } }
                                            Text { anchors.centerIn: parent; text: isLiked ? "❤️" : "♡"; font.pixelSize: 14; color: isLiked ? rose : matchListPage.mid }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: { matchEngine.recordInteraction(authManager.currentUserId, model.match_user_id, isLiked ? "neutral" : "like"); isLiked = !isLiked }
                                            }
                                        }
                                    }
                                } // card Column
                            } // card Rectangle
                        } // delegate Item
                    } // GridView
                } // ScrollView (grid)

                Column {
                    anchors.centerIn: parent; spacing: 16
                    visible: viewMode === "grid" && gridModel.count === 0
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "🔍"; font.pixelSize: 48 }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "No matches found"; font.pixelSize: 18; font.weight: Font.Bold
                        color: matchListPage.dark
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Try a different filter"; font.pixelSize: 13; color: matchListPage.sub
                        Behavior on color { ColorAnimation { duration: 250 } }
                    }
                }

            } // content Item
        } // root ColumnLayout
    } // root Rectangle

    ListModel { id: swipeModel }
    ListModel { id: gridModel }
}
