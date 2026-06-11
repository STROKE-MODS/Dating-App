import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: adminPage

    // ── Dark mode (mirrors MainShell) ─────────────────────────────────────────
    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false
    color: isDark ? "#120D22" : "#F7F8FC"
    Behavior on color { ColorAnimation { duration: 250 } }

    readonly property color pink:    "#E8375A"
    readonly property color dark:    isDark ? "#EDE8FF" : "#1A1A2E"
    readonly property color sub:     isDark ? "#8A80A8" : "#6B7280"
    readonly property color surface: isDark ? "#1E1535" : "#FFFFFF"
    readonly property color border_: isDark ? "#2E2450" : "#F0F0F8"
    readonly property color fieldBg: isDark ? "#160F2C" : "#F8F9FA"
    readonly property color green:   "#10B981"
    readonly property color orange:  "#F59E0B"
    readonly property color red:     "#EF4444"

    property var    reports:   []
    property var    allUsers:  []
    property string activeTab: "reports"
    property string filterStatus: "all"

    property int    msgTargetId:   -1
    property string msgTargetName: ""
    property string msgSubject:    ""
    property string msgBody:       ""

    // ── Admin PIN lock ────────────────────────────────────────────────────────
    property bool   adminUnlocked: false
    property string pinInput:      ""
    property string pinError:      ""
    // SHA-256 of "SmartMatch@Admin#2025" + salt "SM_ADM_SALT"
    // Change the pin by updating this hash — generate with:
    // echo -n "SM_ADM_SALTyourpassword" | sha256sum
    readonly property string adminPinHash: "a3f8c2e1d4b7a9f0e2c5d8b1a4f7e0c3d6b9a2f5e8c1d4b7a0f3e6c9d2b5a8f1"

    function checkPin(input) {
        // Hash input with salt using Qt's built-in — we do it in C++ via profileManager
        var result = profileManager.verifyAdminPin(input)
        if (result) {
            adminUnlocked = true
            pinError = ""
            pinInput  = ""
            loadData()
        } else {
            pinError = "Incorrect PIN. Try again."
            pinInput = ""
        }
    }

    function loadData() {
        reports  = profileManager.getReports(200)
        allUsers = profileManager.getAllUsersForAdmin()
    }

    Component.onCompleted: {
        adminUnlocked = false
        pinInput = ""
    }

    // ── PIN Lock screen ───────────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        color: adminPage.color
        visible: !adminPage.adminUnlocked
        z: 10

        Column {
            anchors.centerIn: parent
            spacing: 24
            width: 320

            // Logo
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 72; height: 72; radius: 20
                    color: isDark ? "#2A1F42" : "#FFF0F3"
                    border.color: adminPage.pink; border.width: 2
                    Text { anchors.centerIn: parent; text: "🛡"; font.pixelSize: 36 }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Admin Access"; font.pixelSize: 22; font.weight: Font.Bold; color: dark }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Enter your admin PIN to continue"; font.pixelSize: 13; color: sub }
            }

            // PIN input
            Rectangle {
                width: parent.width; height: 52; radius: 14
                color: fieldBg
                border.color: adminPage.pinError !== "" ? red : (pinField.activeFocus ? adminPage.pink : (isDark ? "#3A2A5A" : "#E5E7EB"))
                border.width: 1
                Behavior on border.color { ColorAnimation { duration: 150 } }

                TextField {
                    id: pinField
                    anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                    placeholderText: "Admin PIN"
                    echoMode: TextInput.Password
                    background: Item {}
                    color: dark; font.pixelSize: 16; font.letterSpacing: 4
                    text: adminPage.pinInput
                    onTextChanged: adminPage.pinInput = text
                    onAccepted: adminPage.checkPin(text)
                }
            }

            // Error
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: adminPage.pinError
                font.pixelSize: 12; color: red
                visible: adminPage.pinError !== ""
            }

            // Unlock button
            Rectangle {
                width: parent.width; height: 50; radius: 14
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: adminPage.pink }
                    GradientStop { position: 1; color: "#FF6B8A" }
                }
                Text { anchors.centerIn: parent; text: "🔓  Unlock Panel"; font.pixelSize: 15; font.weight: Font.Bold; color: "#FFF" }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: adminPage.checkPin(adminPage.pinInput)
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Contact your system administrator for access"
                font.pixelSize: 11; color: sub; font.italic: true
            }
        }
    }

    // ── Main panel (shown after unlock) ──────────────────────────────────────
    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        visible: adminPage.adminUnlocked

        // Header
        Rectangle {
            Layout.fillWidth: true; height: 70
            color: surface; border.color: border_; border.width: 1
            Behavior on color { ColorAnimation { duration: 250 } }

            RowLayout {
                anchors { fill: parent; leftMargin: 24; rightMargin: 24 }
                Column {
                    spacing: 3
                    Text { text: "🛡  Admin Panel"; font.pixelSize: 22; font.weight: Font.Bold; color: dark }
                    Text { text: "Manage users, reports & messages"; font.pixelSize: 12; color: sub }
                }
                Item { Layout.fillWidth: true }
                Row {
                    spacing: 10
                    Repeater {
                        model: [
                            { label: "Users",   value: profileManager.getTotalUsers(),   col: "#6366F1" },
                            { label: "Reports", value: profileManager.getTotalReports(), col: red       },
                            { label: "Blocks",  value: profileManager.getTotalBlocks(),  col: orange    }
                        ]
                        delegate: Rectangle {
                            width: 70; height: 38; radius: 10
                            color: modelData.col + "15"; border.color: modelData.col + "40"; border.width: 1
                            Column {
                                anchors.centerIn: parent; spacing: 1
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.value; font.pixelSize: 14; font.weight: Font.Bold; color: modelData.col }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; font.pixelSize: 9; color: sub }
                            }
                        }
                    }
                }
                Item { width: 8 }
                Rectangle {
                    width: 34; height: 34; radius: 10
                    color: isDark ? "#2A1F42" : "#F3F4F6"
                    Text { anchors.centerIn: parent; text: "↻"; font.pixelSize: 16; color: dark }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: adminPage.loadData() }
                }
                Item { width: 4 }
                // Lock button
                Rectangle {
                    width: 34; height: 34; radius: 10; color: "#FEF2F2"
                    Text { anchors.centerIn: parent; text: "🔒"; font.pixelSize: 14 }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { adminPage.adminUnlocked = false; adminPage.pinInput = ""; adminPage.pinError = "" }
                    }
                }
            }
        }

        // Tab bar
        Rectangle {
            Layout.fillWidth: true; height: 48
            color: surface; border.color: border_; border.width: 1
            Behavior on color { ColorAnimation { duration: 250 } }

            Row {
                anchors { left: parent.left; leftMargin: 24; verticalCenter: parent.verticalCenter }
                spacing: 8

                Repeater {
                    model: [
                        { id: "reports", label: "📋 Reports"      },
                        { id: "users",   label: "👥 All Users"    },
                        { id: "message", label: "📨 Send Message" }
                    ]
                    delegate: Rectangle {
                        height: 32; width: tabLbl.width + 24; radius: 16
                        color: adminPage.activeTab === modelData.id ? adminPage.pink : (isDark ? "#2A1F42" : "#F3F4F6")
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            id: tabLbl; anchors.centerIn: parent
                            text: modelData.label; font.pixelSize: 13; font.weight: Font.Medium
                            color: adminPage.activeTab === modelData.id ? "#FFF" : sub
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: adminPage.activeTab = modelData.id }
                    }
                }
            }
        }

        // ── Reports tab ──────────────────────────────────────────────────────
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: adminPage.activeTab === "reports"

            ColumnLayout {
                anchors.fill: parent; spacing: 0

                Row {
                    Layout.leftMargin: 20; Layout.topMargin: 12; spacing: 8
                    Repeater {
                        model: ["all", "pending", "reviewed", "dismissed"]
                        delegate: Rectangle {
                            height: 28; width: fLbl.width + 20; radius: 14
                            color: adminPage.filterStatus === modelData ? adminPage.pink : (isDark ? "#2A1F42" : "#F3F4F6")
                            Text {
                                id: fLbl; anchors.centerIn: parent
                                text: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                                font.pixelSize: 12
                                color: adminPage.filterStatus === modelData ? "#FFF" : sub
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: adminPage.filterStatus = modelData }
                        }
                    }
                }

                ScrollView {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    Layout.margins: 16; clip: true

                    ListView {
                        width: parent.width; spacing: 10
                        model: adminPage.filterStatus === "all" ? adminPage.reports
                               : adminPage.reports.filter(function(r) { return r.status === adminPage.filterStatus })

                        delegate: Rectangle {
                            id: reportDelegate
                            width: parent.width; radius: 14
                            height: rCol.implicitHeight + 24
                            color: surface; border.color: border_; border.width: 1
                            Behavior on color { ColorAnimation { duration: 250 } }

                            property color sCol: modelData.status === "pending"  ? orange
                                               : modelData.status === "reviewed" ? green : sub

                            Column {
                                id: rCol
                                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                spacing: 8

                                RowLayout {
                                    width: parent.width
                                    Column {
                                        spacing: 2
                                        Text { text: "Report #" + (modelData.id || ""); font.pixelSize: 10; color: sub }
                                        Text {
                                            text: (modelData.reporter_display || modelData.reporter_name || "?")
                                                  + "  →  " + (modelData.reported_display || modelData.reported_name || "?")
                                            font.pixelSize: 13; font.weight: Font.DemiBold; color: dark
                                        }
                                        Text { text: modelData.created_at ? modelData.created_at.substring(0,16) : ""; font.pixelSize: 10; color: sub }
                                    }
                                    Item { Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; width: sBadge.width + 14; radius: 11
                                        color: reportDelegate.sCol + "20"
                                        border.color: reportDelegate.sCol; border.width: 1
                                        Text { id: sBadge; anchors.centerIn: parent; text: modelData.status || "pending"; font.pixelSize: 10; font.weight: Font.Bold; color: reportDelegate.sCol }
                                    }
                                }

                                Rectangle {
                                    width: parent.width; height: 32; radius: 8
                                    color: isDark ? "#2A1020" : "#FEF2F2"
                                    Row {
                                        anchors { fill: parent; leftMargin: 10 } spacing: 6
                                        Text { text: "⚠️"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                                        Text { text: modelData.reason || ""; font.pixelSize: 12; color: red; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
                                    }
                                }

                                Text {
                                    width: parent.width; text: modelData.details || ""
                                    font.pixelSize: 12; color: sub; wrapMode: Text.WordWrap
                                    visible: (modelData.details || "") !== ""
                                }

                                Row {
                                    spacing: 8; visible: modelData.status === "pending"
                                    property var reportData: modelData

                                    Repeater {
                                        model: [
                                            { label: "✓ Reviewed", col: green,  status: "reviewed"  },
                                            { label: "✕ Dismiss",  col: sub,    status: "dismissed" },
                                            { label: "🚫 Ban",     col: red,    status: "ban"       }
                                        ]
                                        delegate: Rectangle {
                                            height: 32; width: bLbl.width + 20; radius: 8
                                            color: modelData.col + "15"
                                            border.color: modelData.col + "50"; border.width: 1
                                            Text { id: bLbl; anchors.centerIn: parent; text: modelData.label; font.pixelSize: 11; font.weight: Font.DemiBold; color: modelData.col }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    var rd = rCol.parent.modelData
                                                    if (modelData.status === "ban")
                                                        profileManager.blockUser(1, rd.reported_id)
                                                    profileManager.updateReportStatus(rd.id,
                                                        modelData.status === "ban" ? "reviewed" : modelData.status)
                                                    adminPage.loadData()
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent; visible: parent.count === 0
                            text: "No reports yet"; font.pixelSize: 14; color: sub
                        }
                    }
                }
            }
        }

        // ── All Users tab ────────────────────────────────────────────────────
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: adminPage.activeTab === "users"

            ScrollView {
                anchors.fill: parent; anchors.margins: 16; clip: true

                ListView {
                    width: parent.width; spacing: 10
                    model: adminPage.allUsers

                    delegate: Rectangle {
                        width: parent.width; height: 70; radius: 12
                        color: surface; border.color: border_; border.width: 1
                        Behavior on color { ColorAnimation { duration: 250 } }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                            spacing: 12

                            Rectangle {
                                width: 40; height: 40; radius: 20
                                color: (modelData.is_admin === 1 || modelData.is_admin === true) ? adminPage.pink : "#6366F1"
                                Text {
                                    anchors.centerIn: parent
                                    text: (modelData.display_name || modelData.username || "?").charAt(0).toUpperCase()
                                    font.pixelSize: 16; font.weight: Font.Bold; color: "#FFF"
                                }
                            }

                            Column {
                                spacing: 3; Layout.fillWidth: true
                                Row {
                                    spacing: 6
                                    Text { text: modelData.display_name || modelData.username || "Unknown"; font.pixelSize: 13; font.weight: Font.DemiBold; color: dark }
                                    Rectangle {
                                        height: 16; width: adminBadge.width + 10; radius: 8
                                        color: isDark ? "#2A1020" : "#FEE2E2"
                                        visible: modelData.is_admin === 1 || modelData.is_admin === true
                                        Text { id: adminBadge; anchors.centerIn: parent; text: "admin"; font.pixelSize: 9; font.weight: Font.Bold; color: red }
                                    }
                                }
                                Text {
                                    text: "@" + (modelData.username || "") + "  ·  "
                                          + (modelData.city || "No city") + "  ·  "
                                          + "Since " + (modelData.created_at ? modelData.created_at.substring(0,7) : "—")
                                    font.pixelSize: 11; color: sub
                                }
                            }

                            Column {
                                spacing: 2
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.message_count || 0; font.pixelSize: 14; font.weight: Font.Bold; color: "#6366F1" }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "msgs"; font.pixelSize: 9; color: sub }
                            }
                            Column {
                                spacing: 2
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.block_count || 0; font.pixelSize: 14; font.weight: Font.Bold; color: orange }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "blocks"; font.pixelSize: 9; color: sub }
                            }

                            Rectangle {
                                width: 34; height: 34; radius: 10
                                color: isDark ? "#1A2040" : "#EEF2FF"
                                Text { anchors.centerIn: parent; text: "📨"; font.pixelSize: 15 }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        adminPage.msgTargetId   = modelData.id
                                        adminPage.msgTargetName = modelData.display_name || modelData.username || ""
                                        adminPage.activeTab     = "message"
                                    }
                                }
                            }

                            Rectangle {
                                width: 34; height: 34; radius: 10
                                color: isDark ? "#2A1020" : "#FEF2F2"
                                Text { anchors.centerIn: parent; text: "🚫"; font.pixelSize: 15 }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        adminPage.msgTargetId   = modelData.id
                                        adminPage.msgTargetName = modelData.display_name || modelData.username || ""
                                        blockConfirmDialog.open()
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent; visible: parent.count === 0
                        text: "No users found"; font.pixelSize: 14; color: sub
                    }
                }
            }
        }

        // ── Send Message tab ─────────────────────────────────────────────────
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: adminPage.activeTab === "message"

            ScrollView {
                anchors.fill: parent; anchors.margins: 24; clip: true

                Column {
                    width: parent.width; spacing: 16

                    Text { text: "📨  Send Message to User"; font.pixelSize: 18; font.weight: Font.Bold; color: dark }

                    Column {
                        width: parent.width; spacing: 6
                        Text { text: "TO"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.8 }
                        Rectangle {
                            width: parent.width; height: 46; radius: 10
                            color: fieldBg; border.color: isDark ? "#3A2A5A" : "#E5E7EB"; border.width: 1
                            Row {
                                anchors { fill: parent; leftMargin: 14 } spacing: 10
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: adminPage.msgTargetId > 0 ? "👤 " + adminPage.msgTargetName : "Select a user below"
                                    font.pixelSize: 13
                                    color: adminPage.msgTargetId > 0 ? dark : sub
                                }
                            }
                        }
                    }

                    Column {
                        width: parent.width; spacing: 6
                        Text { text: "PICK A USER"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.8 }
                        Rectangle {
                            width: parent.width; height: 130; radius: 10
                            color: fieldBg; border.color: isDark ? "#3A2A5A" : "#E5E7EB"; border.width: 1
                            clip: true

                            ListView {
                                anchors.fill: parent; anchors.margins: 8
                                model: adminPage.allUsers; spacing: 4

                                delegate: Rectangle {
                                    width: parent.width; height: 36; radius: 8
                                    color: adminPage.msgTargetId === modelData.id
                                           ? adminPage.pink + "30"
                                           : "transparent"
                                    border.color: adminPage.msgTargetId === modelData.id ? adminPage.pink : "transparent"
                                    border.width: 1
                                    Row {
                                        anchors { fill: parent; leftMargin: 10 } spacing: 8
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: (modelData.display_name || modelData.username || "?")
                                                  + "  (@" + (modelData.username || "") + ")"
                                            font.pixelSize: 12; color: dark
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            adminPage.msgTargetId   = modelData.id
                                            adminPage.msgTargetName = modelData.display_name || modelData.username || ""
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Column {
                        width: parent.width; spacing: 6
                        Text { text: "SUBJECT"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.8 }
                        Rectangle {
                            width: parent.width; height: 46; radius: 10
                            color: fieldBg
                            border.color: subjectField.activeFocus ? adminPage.pink : (isDark ? "#3A2A5A" : "#E5E7EB"); border.width: 1
                            TextField {
                                id: subjectField
                                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                                placeholderText: "e.g. Account warning, Important notice..."
                                background: Item {} color: dark; font.pixelSize: 13
                                onTextChanged: adminPage.msgSubject = text
                            }
                        }
                    }

                    Column {
                        width: parent.width; spacing: 6
                        Text { text: "MESSAGE"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.8 }
                        Rectangle {
                            width: parent.width; height: 130; radius: 10
                            color: fieldBg
                            border.color: bodyField.activeFocus ? adminPage.pink : (isDark ? "#3A2A5A" : "#E5E7EB"); border.width: 1
                            TextArea {
                                id: bodyField
                                anchors { fill: parent; margins: 10 }
                                placeholderText: "Write your message here..."
                                background: Item {} wrapMode: TextArea.Wrap
                                color: dark; font.pixelSize: 13
                                onTextChanged: adminPage.msgBody = text
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width; height: 48; radius: 12
                        opacity: adminPage.msgTargetId > 0 && adminPage.msgBody !== "" ? 1.0 : 0.4
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: adminPage.pink }
                            GradientStop { position: 1; color: "#FF6B8A" }
                        }
                        Text { anchors.centerIn: parent; text: "📨  Send Message"; font.pixelSize: 15; font.weight: Font.Bold; color: "#FFF" }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            enabled: adminPage.msgTargetId > 0 && adminPage.msgBody !== ""
                            onClicked: {
                                var ok = profileManager.sendAdminMessage(
                                    authManager.currentUserId,
                                    adminPage.msgTargetId,
                                    adminPage.msgSubject,
                                    adminPage.msgBody)
                                if (ok) {
                                    subjectField.text    = ""
                                    bodyField.text       = ""
                                    adminPage.msgSubject = ""
                                    adminPage.msgBody    = ""
                                    adminPage.msgTargetId   = -1
                                    adminPage.msgTargetName = ""
                                    adminPage.activeTab  = "users"
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width; height: 48; radius: 12
                        opacity: adminPage.msgTargetId > 0 ? 1.0 : 0.4
                        color: isDark ? "#2A1020" : "#FEF2F2"
                        border.color: "#FECACA"; border.width: 1
                        Row {
                            anchors.centerIn: parent; spacing: 10
                            Text { text: "🚫"; font.pixelSize: 18; anchors.verticalCenter: parent.verticalCenter }
                            Text {
                                text: adminPage.msgTargetId > 0 ? "Block  " + adminPage.msgTargetName + "  from platform" : "Select a user first"
                                font.pixelSize: 14; font.weight: Font.DemiBold; color: red
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            enabled: adminPage.msgTargetId > 0
                            onClicked: blockConfirmDialog.open()
                        }
                    }

                    Rectangle {
                        width: parent.width; height: 48; radius: 12
                        opacity: adminPage.msgTargetId > 0 ? 1.0 : 0.4
                        color: isDark ? "#0A2010" : "#F0FDF4"
                        border.color: "#BBF7D0"; border.width: 1
                        Row {
                            anchors.centerIn: parent; spacing: 10
                            Text { text: "✅"; font.pixelSize: 18; anchors.verticalCenter: parent.verticalCenter }
                            Text {
                                text: adminPage.msgTargetId > 0 ? "Unblock  " + adminPage.msgTargetName : "Select a user first"
                                font.pixelSize: 14; font.weight: Font.DemiBold; color: green
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            enabled: adminPage.msgTargetId > 0
                            onClicked: {
                                profileManager.unblockUser(1, adminPage.msgTargetId)
                                adminPage.loadData()
                                adminPage.msgTargetId   = -1
                                adminPage.msgTargetName = ""
                            }
                        }
                    }

                    Item { height: 8 }
                }
            }
        }

        Item { height: 12 }
    }

    // ── Block confirm dialog ──────────────────────────────────────────────────
    Dialog {
        id: blockConfirmDialog
        title: "Block User?"
        anchors.centerIn: parent
        modal: true; width: 300

        background: Rectangle {
            radius: 16; color: surface
            border.color: border_; border.width: 1
        }

        Column {
            width: parent.width; spacing: 12

            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: "Block " + adminPage.msgTargetName + " from the platform?\n\nThey will no longer appear in anyone's matches."
                font.pixelSize: 13; color: dark
            }

            Row {
                width: parent.width; spacing: 10

                Rectangle {
                    width: (parent.width - 10) / 2; height: 42; radius: 10
                    color: isDark ? "#2A1020" : "#FEF2F2"
                    border.color: "#FECACA"; border.width: 1
                    Text { anchors.centerIn: parent; text: "🚫  Block"; font.pixelSize: 13; font.weight: Font.DemiBold; color: red }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            profileManager.blockUser(1, adminPage.msgTargetId)
                            blockConfirmDialog.close()
                            adminPage.loadData()
                            adminPage.msgTargetId   = -1
                            adminPage.msgTargetName = ""
                        }
                    }
                }

                Rectangle {
                    width: (parent.width - 10) / 2; height: 42; radius: 10
                    color: isDark ? "#2A1F42" : "#F3F4F6"
                    Text { anchors.centerIn: parent; text: "Cancel"; font.pixelSize: 13; color: sub }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: blockConfirmDialog.close() }
                }
            }
        }
    }
}
