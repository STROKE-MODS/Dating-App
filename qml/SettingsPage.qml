import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: settingsPage
    anchors.fill: parent

    // ── Theme (mirrors MainShell) ─────────────────────────────────────────
    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false

    readonly property color pink:      "#E8375A"
    readonly property color pinkLight: "#FF6B8A"
    readonly property color dark:      isDark ? "#EDE8FF" : "#1A1A2E"
    readonly property color sub:       isDark ? "#8A80A8" : "#6B7280"
    readonly property color surface:   isDark ? "#1E1535" : "#FFFFFF"
    readonly property color bg:        isDark ? "#120D22" : "#F7F8FC"
    readonly property color fieldBg:   isDark ? "#160F2C" : "#F8F9FA"
    readonly property color border_:   isDark ? "#2E2450" : "#E5E7EB"
    readonly property color divider:   isDark ? "#2A2040" : "#F3F4F6"
    readonly property color green:     "#10B981"
    readonly property color errColor:  "#EF4444"

    color: bg
    Behavior on color { ColorAnimation { duration: 250 } }

    property string matchMode:       ""
    property string editDisplayName: ""
    property string editBio:         ""
    property string statusMessage:   ""
    property string pageError:       ""

    // Privacy toggles
    property bool hideAge:      false
    property bool hideCity:     false
    property bool hideGender:   false
    property bool hideLastSeen: false

    ScrollView {
        anchors.fill: parent
        clip: true

        ColumnLayout {
            width: settingsPage.width
            spacing: 0

            // ── Page header ───────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                height: 80
                color: surface
                border.color: border_; border.width: 1

                Row {
                    anchors { fill: parent; leftMargin: 28; rightMargin: 28 }
                    spacing: 0

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Text { text: "Settings"; font.pixelSize: 26; font.weight: Font.Bold; color: dark }
                        Text { text: "Manage your account & privacy"; font.pixelSize: 13; color: sub }
                    }
                }
            }

            Item { height: 20 }

            // ── Alerts ────────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 24; Layout.rightMargin: 24
                height: pageError !== "" ? 44 : 0; visible: height > 0; radius: 8
                color: isDark ? "#2A1020" : "#FEF2F2"; border.color: isDark ? "#6B2030" : "#FECACA"; border.width: 1
                Behavior on height { NumberAnimation { duration: 180 } }
                Text { anchors.centerIn: parent; text: pageError; color: errColor; font.pixelSize: 13 }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 24; Layout.rightMargin: 24
                height: statusMessage !== "" ? 44 : 0; visible: height > 0; radius: 8
                color: isDark ? "#0A2010" : "#F0FDF4"; border.color: isDark ? "#1A5030" : "#BBF7D0"; border.width: 1
                Behavior on height { NumberAnimation { duration: 180 } }
                Text { anchors.centerIn: parent; text: statusMessage; color: green; font.pixelSize: 13 }
            }

            Item { height: 12 }

            // ── Match Preferences ─────────────────────────────────────────
            SettingsSection {
                title: "Match Preferences"
                icon: "🎯"

                RowLayout {
                    width: parent.width; spacing: 12

                    Repeater {
                        model: [
                            { mode: "similar",  icon: "🤝", label: "Find Similar",  desc: "People like you" },
                            { mode: "opposite", icon: "⚡", label: "Find Opposite", desc: "Complementary match" }
                        ]
                        delegate: Rectangle {
                            Layout.fillWidth: true; height: 90; radius: 12
                            color: settingsPage.matchMode === modelData.mode ? (isDark ? "#2D1040" : "#FFF0F3") : (isDark ? "#1A1535" : "#F9FAFB")
                            border.color: settingsPage.matchMode === modelData.mode ? pink : border_
                            border.width: settingsPage.matchMode === modelData.mode ? 2 : 1
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Column {
                                anchors.centerIn: parent; spacing: 6
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icon; font.pixelSize: 22 }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; font.pixelSize: 13; font.weight: Font.DemiBold; color: dark }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.desc; font.pixelSize: 11; color: sub }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: settingsPage.applyMatchMode(modelData.mode)
                            }
                        }
                    }
                }
            }

            Item { height: 16 }

            // ── Privacy & Visibility ──────────────────────────────────────
            SettingsSection {
                title: "Privacy & Visibility"
                icon: "🔒"

                Column {
                    width: parent.width; spacing: 0

                    Repeater {
                        model: [
                            { label: "Hide my age",         sub: "Others won't see your age",          prop: "hideAge"      },
                            { label: "Hide my city",        sub: "Your location stays private",         prop: "hideCity"     },
                            { label: "Hide my gender",      sub: "Gender won't show on your profile",   prop: "hideGender"   },
                            { label: "Hide last seen",      sub: "Others can't see when you were online",prop: "hideLastSeen" }
                        ]
                        delegate: Column {
                            width: parent.width
                            Rectangle {
                                width: parent.width; height: 62
                                color: "transparent"

                                Row {
                                    anchors { fill: parent; leftMargin: 2; rightMargin: 2 }
                                    spacing: 12

                                    Column {
                                        width: parent.width - 60
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 3
                                        Text { text: modelData.label; font.pixelSize: 14; font.weight: Font.Medium; color: dark }
                                        Text { text: modelData.sub; font.pixelSize: 12; color: sub }
                                    }

                                    // Toggle switch
                                    Rectangle {
                                        width: 48; height: 26; radius: 13
                                        anchors.verticalCenter: parent.verticalCenter
                                        property bool on: settingsPage[modelData.prop]
                                        color: on ? pink : (isDark ? "#3A3050" : "#E5E7EB")
                                        Behavior on color { ColorAnimation { duration: 200 } }

                                        Rectangle {
                                            width: 20; height: 20; radius: 10
                                            color: isDark ? "#EDE8FF" : surface
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: parent.on ? parent.width - width - 3 : 3
                                            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                        }

                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: settingsPage[modelData.prop] = !settingsPage[modelData.prop]
                                        }
                                    }
                                }
                            }
                            // Divider (not last)
                            Rectangle {
                                width: parent.width; height: 1; color: divider
                                visible: index < 3
                            }
                        }
                    }
                }
            }

            Item { height: 16 }

            Rectangle {
                            Layout.fillWidth: true
                            Layout.leftMargin: 24; Layout.rightMargin: 24
                            height: 52; radius: 12
                            color: isDark ? "#1E1535" : "#F8F4FC"
                            border.color: isDark ? "#4A2E6A" : "#D0B0DC"; border.width: 1

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (typeof mainStackView !== "undefined" && mainStackView)
                                        mainStackView.push("qrc:/qml/CommStyleQuiz.qml",
                                            { "userId": authManager.currentUserId, "stackView": mainStackView })
                                }

                                Row {
                                    anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                                    spacing: 12

                                    Text { text: "💬"; font.pixelSize: 20; anchors.verticalCenter: parent.verticalCenter }

                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                        Text { text: "Communication Style Quiz"; font.pixelSize: 14; font.weight: Font.DemiBold; color: dark }
                                        Text {
                                            text: {
                                                var s = profileManager.getCommStyle(authManager.currentUserId)
                                                return (s && s !== "null") ? ("Current: " + s + " — tap to retake") : "Not taken yet — tap to start"
                                            }
                                            font.pixelSize: 11; color: sub
                                        }
                                    }

                                    Item { Layout.fillWidth: true; height: 1 }
                                    Text { text: "›"; font.pixelSize: 20; color: sub; anchors.verticalCenter: parent.verticalCenter }
                                }
                            }
                        }

            Item { height: 16 }

            // ── Account quick edit ────────────────────────────────────────
            SettingsSection {
                title: "Account Info"
                icon: "👤"

                Column {
                    width: parent.width; spacing: 14

                    // Display name
                    Column {
                        width: parent.width; spacing: 6
                        Text { text: "DISPLAY NAME"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.5 }
                        Rectangle {
                            width: parent.width; height: 46; radius: 10
                            color: fieldBg; border.color: dnField.activeFocus ? pink : border_; border.width: 1
                            Behavior on border.color { ColorAnimation { duration: 150 } }
                            TextField {
                                id: dnField
                                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                                text: editDisplayName; background: Item {}
                                color: dark; font.pixelSize: 14
                                onTextChanged: editDisplayName = text
                            }
                        }
                    }

                    // Bio
                    Column {
                        width: parent.width; spacing: 6
                        Text { text: "BIO"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.5 }
                        Rectangle {
                            width: parent.width; height: 90; radius: 10
                            color: fieldBg; border.color: bioField.activeFocus ? pink : border_; border.width: 1
                            Behavior on border.color { ColorAnimation { duration: 150 } }
                            TextArea {
                                id: bioField
                                anchors { fill: parent; margins: 10 }
                                text: editBio; background: Item {}
                                wrapMode: TextArea.Wrap; color: dark; font.pixelSize: 14
                                onTextChanged: editBio = text
                            }
                        }
                    }

                    // Save button
                    Rectangle {
                        width: parent.width; height: 46; radius: 10
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: pink }
                            GradientStop { position: 1; color: pinkLight }
                        }
                        Text { anchors.centerIn: parent; text: "Save Changes"; font.pixelSize: 14; font.weight: Font.DemiBold; color: "#FFF" }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: settingsPage.saveAccount() }
                    }
                }
            }

            Item { height: 16 }

            // ── Notifications ─────────────────────────────────────────────
            SettingsSection {
                title: "Notifications"
                icon: "🔔"

                Column {
                    width: parent.width; spacing: 0

                    Repeater {
                        model: [
                            { label: "New match alerts",    sub: "Get notified on new matches",      prop: "notifMatches"  },
                            { label: "Chat messages",       sub: "Message notifications",            prop: "notifMessages" },
                            { label: "Chat requests",       sub: "When someone wants to connect",   prop: "notifRequests" }
                        ]
                        delegate: Column {
                            width: parent.width
                            property bool notifMatches:  true
                            property bool notifMessages: true
                            property bool notifRequests: true

                            Rectangle {
                                width: parent.width; height: 62; color: "transparent"
                                Row {
                                    anchors { fill: parent; leftMargin: 2; rightMargin: 2 } spacing: 12
                                    Column {
                                        width: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                                        Text { text: modelData.label; font.pixelSize: 14; font.weight: Font.Medium; color: dark }
                                        Text { text: modelData.sub; font.pixelSize: 12; color: sub }
                                    }
                                    Rectangle {
                                        width: 48; height: 26; radius: 13
                                        anchors.verticalCenter: parent.verticalCenter
                                        property bool on: true
                                        color: on ? pink : (isDark ? "#3A3050" : "#E5E7EB")
                                        Behavior on color { ColorAnimation { duration: 200 } }
                                        Rectangle {
                                            width: 20; height: 20; radius: 10; color: isDark ? "#EDE8FF" : surface
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: parent.on ? parent.width - width - 3 : 3
                                            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: parent.on = !parent.on }
                                    }
                                }
                            }
                            Rectangle { width: parent.width; height: 1; color: divider; visible: index < 2 }
                        }
                    }
                }
            }

            Item { height: 16 }

            // ── Danger zone ───────────────────────────────────────────────
            SettingsSection {
                title: "Account Actions"
                icon: "⚠"
                dangerMode: true

                Column {
                    width: parent.width; spacing: 10

                    Rectangle {
                        width: parent.width; height: 46; radius: 10; color: isDark ? "#1A1535" : "#F3F4F6"
                        Row {
                            anchors { fill: parent; leftMargin: 16 } spacing: 10
                            Text { text: "↻"; font.pixelSize: 16; color: sub; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "Refresh All Matches"; font.pixelSize: 14; color: dark; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                matchEngine.refreshMatches(authManager.currentUserId)
                                settingsPage.statusMessage = "✓ Matches refresh started"
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width; height: 46; radius: 10
                        color: isDark ? "#2A1020" : "#FEF2F2"; border.color: isDark ? "#6B2030" : "#FECACA"; border.width: 1
                        Row {
                            anchors { fill: parent; leftMargin: 16 } spacing: 10
                            Text { text: "↩"; font.pixelSize: 16; color: pink; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "Sign Out"; font.pixelSize: 14; font.weight: Font.DemiBold; color: pink; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: logoutDialog.open()
                        }
                    }
                }
            }

            Item { height: 32 }
        }
    }

    // ── Reusable section card ─────────────────────────────────────────────
    component SettingsSection: Rectangle {
        property string title: ""
        property string icon:  ""
        property bool dangerMode: false
        default property alias content: contentCol.data

        Layout.fillWidth: true
        Layout.leftMargin: 24; Layout.rightMargin: 24
        radius: 14; color: surface
        border.color: dangerMode ? (isDark ? "#6B2030" : "#FECACA") : border_; border.width: 1
        implicitHeight: sectionCol.implicitHeight + 32

        Column {
            id: sectionCol
            anchors { fill: parent; margins: 20 }
            spacing: 16

            // Section header
            Row {
                spacing: 10
                Rectangle {
                    width: 32; height: 32; radius: 8
                    color: dangerMode ? (isDark ? "#2A1020" : "#FEF2F2") : (isDark ? "#2A1040" : "#FFF0F3")
                    Text { anchors.centerIn: parent; text: icon; font.pixelSize: 16 }
                }
                Text {
                    text: title; font.pixelSize: 15; font.weight: Font.DemiBold
                    color: dangerMode ? errColor : dark
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Divider
            Rectangle { width: parent.width; height: 1; color: divider }

            // Content slot
            Column { id: contentCol; width: parent.width; spacing: 12 }
        }
    }

    // ── Logout dialog ─────────────────────────────────────────────────────
    Dialog {
        id: logoutDialog
        title: "Sign out?"
        anchors.centerIn: parent
        standardButtons: Dialog.Yes | Dialog.No
        onAccepted: authManager.logout()
        Label { text: "Are you sure you want to sign out?"; wrapMode: Text.WordWrap }
    }

    // ── Logic ─────────────────────────────────────────────────────────────
    function loadSettings() {
        var uid = authManager.currentUserId
        matchMode = profileManager.getMatchMode(uid)
        var p = profileManager.getProfile(uid)
        editDisplayName = p.display_name || ""
        editBio = p.bio || ""
    }

    function applyMatchMode(mode) {
        if (profileManager.setMatchMode(authManager.currentUserId, mode)) {
            matchMode = mode
            matchEngine.refreshMatches(authManager.currentUserId)
            statusMessage = "✓ Match mode updated"
            pageError = ""
        } else {
            pageError = "Failed to update match mode"
        }
    }

    function saveAccount() {
        var p = profileManager.getProfile(authManager.currentUserId)
        var data = {
            display_name: editDisplayName,
            age:          p.age    || 25,
            gender:       p.gender || "Male",
            bio:          editBio,
            image_path:   p.image_path || "",
            city:         p.city       || "",
            latitude:     p.latitude   || 0,
            longitude:    p.longitude  || 0
        }
        if (profileManager.saveProfile(authManager.currentUserId, data)) {
            statusMessage = "✓ Account updated"
            pageError = ""
        } else {
            pageError = "Failed to save changes"
        }
    }

    Component.onCompleted: loadSettings()
}
