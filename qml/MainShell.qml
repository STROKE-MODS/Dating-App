import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: mainShell
    anchors.fill: parent
    color: darkMode ? "#1A1030" : "#F4F2EF"

    Behavior on color { ColorAnimation { duration: 250 } }

    // ── Dark mode property (shared with all child pages) ──────────────────
    property bool darkMode: false

    readonly property color pink:      "#D4416B"
    readonly property color pinkLight: "#F0708A"
    readonly property color pinkPale:  "#FCF0F4"
    readonly property color dark:      darkMode ? "#F0EEFF" : "#1C1826"
    readonly property color sub:       darkMode ? "#9590A8" : "#8A8499"
    readonly property color surface:   darkMode ? "#2A1F42" : "#FFFFFF"
    readonly property color activeBg:  darkMode ? "#2D1A4E" : "#FDF3F6"
    readonly property color sidebarBg: darkMode ? "#1C1030" : "#FFFFFF"
    readonly property color accent:    "#7C5CBF"

    property string currentPage: "matches"

    Component.onCompleted: {

        Qt.callLater(refreshPendingCount)
        Qt.callLater(refreshInboxCount)
    }

    // Live pending-request count — only pending chat requests (no getUnreadCount mismatch)
    property int unreadInboxCount: 0

    function refreshInboxCount() {
            var uid = authManager.currentUserId
            if (uid <= 0) { mainShell.unreadInboxCount = 0; return }
            mainShell.unreadInboxCount = profileManager.getUnreadAdminMessages(uid)
        }

        function refreshPendingCount() {
                var uid = authManager.currentUserId
                if (uid <= 0) { mainShell.pendingCount = 0; return }
                var r = chatManager.getPendingRequests(uid)
                mainShell.pendingCount = r ? r.length : 0
            }

    // Throttle: don't re-query more than once per 2 s
    Timer {
        id: pendingThrottle
        interval: 2000; repeat: false; running: false
        onTriggered: mainShell.refreshPendingCount()
    }
    Timer {
            id: inboxRefreshTimer
            interval: 30000; repeat: true; running: authManager.currentUserId > 0
            onTriggered: mainShell.refreshInboxCount()
        }

    function schedulePendingRefresh() {
        if (!pendingThrottle.running) pendingThrottle.start()
    }

    Connections {
        target: chatManager
        function onChatRequestAnswered(requestId, accepted) { mainShell.schedulePendingRefresh() }
        function onNewMessage(requestId)                    { mainShell.schedulePendingRefresh() }
    }
    Connections {
        target: notifPoller
        function onNewChatRequest(fromUserId, fromName) { mainShell.schedulePendingRefresh() }
    }
    Connections {
        target: authManager
        function onSessionChanged() { Qt.callLater(mainShell.refreshPendingCount) }
    }

    // ── Root StackView — handles sub-page navigation (ChatPage, Quiz, etc.) ──
    StackView {
        id: mainStackView
        objectName: "mainStackView"
        anchors.fill: parent

        initialItem: shellLayout
    }

    // ── Shell layout (sidebar + content) ─────────────────────────────────
    Component {
        id: shellLayout

        Item {
            anchors.fill: parent

            Row {
                anchors.fill: parent

                // ── Sidebar ────────────────────────────────────────────────
                Rectangle {
                    width: 220
                    height: parent.height
                    color: sidebarBg

                    Behavior on color { ColorAnimation { duration: 250 } }

                    // Right border
                    Rectangle {
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        width: 1
                        color: darkMode ? "#30FFFFFF" : "#ECEAF3"
                    }

                    Column {
                        anchors.fill: parent
                        spacing: 0

                        // ── Logo block ────────────────────────────────────
                        Rectangle {
                            width: parent.width
                            height: 76
                            color: "transparent"

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 11

                                Rectangle {
                                    width: 42; height: 42; radius: 14
                                    color: darkMode ? "#2A1F42" : "#1C1826"

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 0
                                        Text { text: "♥"; color: pink; font.pixelSize: 17 }
                                        Text { text: "♥"; color: pinkLight; font.pixelSize: 11; bottomPadding: 5 }
                                    }
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2
                                    Text {
                                        text: "SmartMatch"
                                        font.pixelSize: 15
                                        font.weight: Font.Bold
                                        color: dark
                                        font.letterSpacing: -0.3
                                    }
                                    Text {
                                            text: "Find your match"
                                            font.pixelSize: 10
                                            color: sub
                                        }
                                }
                            }
                        }

                        Rectangle { width: parent.width; height: 1; color: darkMode ? "#30FFFFFF" : "#F0EEF7" }
                        Item { width: 1; height: 20 }

                        Text {
                            x: 18
                            text: "DISCOVER"
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            color: darkMode ? "#6B6080" : "#C0BBCE"
                            font.letterSpacing: 1.8
                        }

                        Item { width: 1; height: 10 }

                        // ── Nav items ────────────────────────────────────
                        Repeater {
                            model: [
                                                            { id: "matches",   icon: "♥",  label: "Matches"      },
                                                            { id: "chats",     icon: "✉",  label: "Messages"     },
                                                            { id: "analytics", icon: "📊", label: "ML Analytics" },
                                                            { id: "profile",   icon: "◉",  label: "My Profile"   },
                                                            { id: "settings",  icon: "✦",  label: "Settings"     },
                                                            { id: "inbox",     icon: "📬",  label: "Inbox"        },
                                                            { id: "admin",     icon: "🛡",  label: "Admin"        }
                                                        ]
                            delegate: Item {
                                            width: parent.width
                                            height: (modelData.id === "admin" && !profileManager.isAdmin(authManager.currentUserId)) ? 0 : 48
                                            visible: modelData.id !== "admin" || profileManager.isAdmin(authManager.currentUserId)

                                Rectangle {
                                    visible: mainShell.currentPage === modelData.id
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    width: 4; height: 28; radius: 2
                                    color: pink
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    radius: 12
                                    color: mainShell.currentPage === modelData.id ? activeBg : "transparent"

                                    Behavior on color { ColorAnimation { duration: 160 } }

                                    Row {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 14
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 12

                                        Rectangle {
                                            width: 30; height: 30; radius: 9
                                            color: mainShell.currentPage === modelData.id ? pink : (darkMode ? "#2A1F42" : "#F2F0F8")
                                            Behavior on color { ColorAnimation { duration: 160 } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.icon
                                                font.pixelSize: 13
                                                color: mainShell.currentPage === modelData.id ? "white" : sub
                                            }
                                        }

                                        Text {
                                            text: modelData.label
                                            font.pixelSize: 13
                                            font.weight: mainShell.currentPage === modelData.id ? Font.DemiBold : Font.Normal
                                            color: mainShell.currentPage === modelData.id ? dark : sub
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }

                                    // Notification badge
                                    // Chats notification badge
                                    Rectangle {
                                                visible: modelData.id === "chats" && mainShell.pendingCount > 0
                                                anchors.right: parent.right
                                                anchors.rightMargin: 12
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 20; height: 20; radius: 10
                                                color: pink

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: mainShell.pendingCount
                                                    font.pixelSize: 10
                                                    font.weight: Font.Bold
                                                    color: "white"
                                                }
                                            }
                           // Inbox unread badge
                                    Rectangle {
                                                                            visible: modelData.id === "inbox" && mainShell.unreadInboxCount > 0
                                                                            anchors.right: parent.right
                                                                            anchors.rightMargin: 12
                                                                            anchors.verticalCenter: parent.verticalCenter
                                                                            width: 20; height: 20; radius: 10
                                                                            color: "#6366F1"

                                                                            Text {
                                                                                anchors.centerIn: parent
                                                                                text: mainShell.unreadInboxCount
                                                                                font.pixelSize: 10
                                                                                font.weight: Font.Bold
                                                                                color: "white"
                                                                            }
                                                                        }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: mainShell.currentPage = modelData.id
                                    }
                                }
                            }
                        }

                        Item { width: 1; height: 20 }
                        Rectangle { width: parent.width - 20; x: 10; height: 1; color: darkMode ? "#30FFFFFF" : "#F0EEF7" }
                        Item { width: 1; height: 16 }

                        // ── Dark mode toggle ──────────────────────────────
                        Rectangle {
                            width: parent.width - 20
                            x: 10
                            height: 48
                            radius: 12
                            color: darkMode ? "#2A1F42" : "#F7F5FF"

                            Behavior on color { ColorAnimation { duration: 250 } }

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 10

                                Text {
                                    text: darkMode ? "🌙" : "☀️"
                                    font.pixelSize: 16
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: darkMode ? "Dark Mode" : "Light Mode"
                                    font.pixelSize: 13
                                    font.weight: Font.Medium
                                    color: dark
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            // Toggle switch
                            Rectangle {
                                width: 40; height: 22; radius: 11
                                anchors.right: parent.right
                                anchors.rightMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                color: darkMode ? pink : "#D1D5DB"
                                Behavior on color { ColorAnimation { duration: 200 } }

                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    color: "white"
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: darkMode ? parent.width - width - 3 : 3
                                    Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mainShell.darkMode = !mainShell.darkMode
                            }
                        }

                        Item { width: 1; height: 12 }
                        Rectangle { width: parent.width - 20; x: 10; height: 1; color: darkMode ? "#30FFFFFF" : "#F0EEF7" }
                        Item { width: 1; height: 16 }

                        // ── User card ─────────────────────────────────────
                        Rectangle {
                            width: parent.width - 20
                            x: 10
                            height: 64
                            radius: 14
                            color: darkMode ? "#2A1F42" : "#F7F5FF"

                            Behavior on color { ColorAnimation { duration: 250 } }

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 10

                                Rectangle {
                                    width: 38; height: 38; radius: 19
                                    color: darkMode ? "#3D2A5E" : "#1C1826"

                                    Text {
                                        anchors.centerIn: parent
                                        text: authManager.currentUsername.length > 0
                                              ? authManager.currentUsername.charAt(0).toUpperCase() : "?"
                                        font.pixelSize: 16; font.weight: Font.Bold; color: pinkLight
                                    }
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2
                                    Text {
                                        text: authManager.currentUsername
                                        font.pixelSize: 13; font.weight: Font.DemiBold; color: dark
                                        width: 100; elide: Text.ElideRight
                                    }
                                    Text {
                                                                                text: "SmartMatch member"
                                                                                font.pixelSize: 10
                                                                                color: sub
                                                                            }
                                }
                            }

                            Rectangle {
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 30; height: 30; radius: 9
                                color: darkMode ? "#3D2A5E" : "#EEEAFF"

                                Text { anchors.centerIn: parent; text: "↩"; font.pixelSize: 13; color: accent }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: authManager.logout()
                                }
                            }
                        }

                        Item { width: 1; height: 16 }
                    }
                }

                // ── Content area ──────────────────────────────────────────
                                Item {
                                    width: parent.width - 220
                                    height: parent.height

                                    MatchListPage {
                                        anchors.fill: parent
                                        visible: mainShell.currentPage === "matches"
                                    }
                                    ChatRequestsPage {
                                        anchors.fill: parent
                                        visible: mainShell.currentPage === "chats"
                                    }
                                    AnalyticsPage {
                                        anchors.fill: parent
                                        visible: mainShell.currentPage === "analytics"
                                    }
                                    MyProfilePage {
                                        anchors.fill: parent
                                        visible: mainShell.currentPage === "profile"
                                    }
                                    SettingsPage {
                                                                            anchors.fill: parent
                                                                            visible: mainShell.currentPage === "settings"
                                                                        }
                                    InboxPage {
                                                anchors.fill: parent
                                                visible: mainShell.currentPage === "inbox"
                                                }
                                    AdminPage {
                                                anchors.fill: parent
                                                visible: mainShell.currentPage === "admin"
                                            }
                                }
            }
        }
    }
}
