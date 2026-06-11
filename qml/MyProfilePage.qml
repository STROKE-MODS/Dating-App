import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: myProfilePage
    anchors.fill: parent

    // ── Theme ─────────────────────────────────────────────────────────────
    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false

    readonly property color pink:        "#E8375A"
    readonly property color pinkLight:   "#FF6B8A"
    readonly property color accent:      "#7C5CBF"
    readonly property color green:       "#22C55E"
    readonly property color errColor:    "#EF4444"
    readonly property color bg:          isDark ? "#120D22" : "#F0EEF8"
    readonly property color surface:     isDark ? "#1D1535" : "#FFFFFF"
    readonly property color border_:     isDark ? "#2E2450" : "#E4E0F4"
    readonly property color textMain:    isDark ? "#EDE8FF" : "#1A1030"
    readonly property color textSub:     isDark ? "#8A80A8" : "#7C6A9A"
    readonly property color fieldBg:     isDark ? "#160F2C" : "#F4F2FC"
    readonly property color leftBg:      isDark ? "#180F2A" : "#FFFFFF"

    color: bg
    Behavior on color { ColorAnimation { duration: 260 } }

    // ── State ─────────────────────────────────────────────────────────────
    property var    profile:       ({})
    property var    traits:        ({})
    property string matchMode:     "similar"
    property bool   editing:       false
    property bool   editingTraits: false
    property string pageError:     ""
    property string statusMsg:     ""

    property string editDisplayName: ""
    property string editBio:         ""
    property string editCity:        ""
    property int    editAge:         25
    property string editGender:      "Male"
    property string editImagePath:   ""

    Timer { interval: 3000; running: statusMsg !== ""; repeat: false; onTriggered: statusMsg = "" }
    Timer { interval: 4000; running: pageError !== ""; repeat: false; onTriggered: pageError = "" }

    // ════════════════════════════════════════════════════════════════════
    // LEFT PANEL  (fixed 240px)
    // ════════════════════════════════════════════════════════════════════
    Rectangle {
        id: leftPanel
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        width: 240
        color: leftBg
        border.color: border_
        border.width: 1
        Behavior on color { ColorAnimation { duration: 260 } }

        ScrollView {
            anchors.fill: parent
            clip: true

            Column {
                width: leftPanel.width
                spacing: 0
                bottomPadding: 24

                // ── Avatar hero ───────────────────────────────────────────
                Rectangle {
                    width: parent.width
                    height: 210
                    color: "transparent"

                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: isDark ? "#2A1040" : "#FFF0F5" }
                            GradientStop { position: 1.0; color: leftBg }
                        }
                    }

                    Column {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: 24
                        spacing: 10

                        Item {
                            width: 100
                            height: 100
                            anchors.horizontalCenter: parent.horizontalCenter

                            Rectangle {
                                anchors.centerIn: parent
                                width: 100; height: 100; radius: 50
                                color: "transparent"
                                border.width: 2
                                border.color: pink + "50"
                            }

                            Rectangle {
                                id: avatarCircle
                                anchors.centerIn: parent
                                width: 88; height: 88; radius: 44
                                gradient: Gradient {
                                    GradientStop { position: 0; color: pink }
                                    GradientStop { position: 1; color: pinkLight }
                                }

                                Image {
                                    id: profilePhoto
                                    anchors.fill: parent
                                    property string rawPath: editing
                                        ? editImagePath
                                        : (profile.image_path || "")
                                    source: {
                                        if (!rawPath || rawPath === "") return ""
                                        var l = rawPath.toLowerCase()
                                        if (l.endsWith(".webp") || l.endsWith(".avif")) return ""
                                        return rawPath.startsWith("file:") ? rawPath : "file:///" + rawPath
                                    }
                                    fillMode: Image.PreserveAspectCrop
                                    visible: source !== "" && status === Image.Ready
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: profilePhoto.source === "" || profilePhoto.status !== Image.Ready
                                    text: {
                                        var n = editing ? editDisplayName : (profile.display_name || "?")
                                        return n.charAt(0).toUpperCase()
                                    }
                                    font.pixelSize: 32
                                    font.weight: Font.Bold
                                    color: "white"
                                }
                            }

                            Rectangle {
                                width: 14; height: 14; radius: 7
                                color: green
                                border.color: leftBg
                                border.width: 2
                                anchors.right: avatarCircle.right
                                anchors.bottom: avatarCircle.bottom
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: profile.display_name || "Your Name"
                            font.pixelSize: 16
                            font.weight: Font.Bold
                            color: textMain
                        }

                        Text {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    text: {
                                                        var a = profile.age ? profile.age + " yrs" : ""
                                                        var c = profile.city || ""
                                                        if (a && c) return a + " · " + c
                                                        return a || c
                                                    }
                                                    font.pixelSize: 12
                                                    color: textSub
                                                }

                                                // ── Following / Followers / Member Since ──────────
                                                Item { width: 1; height: 10 }

                                                Row {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    spacing: 20

                                                    property int    following:   profileManager.getFollowingCount(authManager.currentUserId)
                                                    property int    followers:   profileManager.getFollowersCount(authManager.currentUserId)
                                                    property string memberSince: {
                                                        var d = profileManager.getMemberSince(authManager.currentUserId)
                                                        return d ? d.substring(0, 7) : "—"
                                                    }

                                                    Column {
                                                        spacing: 3
                                                        Text {
                                                            anchors.horizontalCenter: parent.horizontalCenter
                                                            text: parent.parent.following
                                                            font.pixelSize: 15; font.weight: Font.Bold; color: textMain
                                                        }
                                                        Text {
                                                            anchors.horizontalCenter: parent.horizontalCenter
                                                            text: "Following"; font.pixelSize: 10; color: textSub
                                                        }
                                                        MouseArea {
                                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                            onClicked: {
                                                                var nav = typeof mainStackView !== "undefined" ? mainStackView : null
                                                                if (nav) nav.push("qrc:/qml/FollowListPage.qml", {
                                                                    userId: authManager.currentUserId,
                                                                    listType: "following", stackView: nav })
                                                            }
                                                        }
                                                    }

                                                    Rectangle { width: 1; height: 30; color: textSub + "40" }

                                                    Column {
                                                        spacing: 3
                                                        Text {
                                                            anchors.horizontalCenter: parent.horizontalCenter
                                                            text: parent.parent.followers
                                                            font.pixelSize: 15; font.weight: Font.Bold; color: textMain
                                                        }
                                                        Text {
                                                            anchors.horizontalCenter: parent.horizontalCenter
                                                            text: "Followers"; font.pixelSize: 10; color: textSub
                                                        }
                                                        MouseArea {
                                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                            onClicked: {
                                                                var nav = typeof mainStackView !== "undefined" ? mainStackView : null
                                                                if (nav) nav.push("qrc:/qml/FollowListPage.qml", {
                                                                    userId: authManager.currentUserId,
                                                                    listType: "followers", stackView: nav })
                                                            }
                                                        }
                                                    }

                                                    Rectangle { width: 1; height: 30; color: textSub + "40" }

                                                    Column {
                                                        spacing: 3
                                                        Text {
                                                            anchors.horizontalCenter: parent.horizontalCenter
                                                            text: parent.parent.memberSince
                                                            font.pixelSize: 15; font.weight: Font.Bold; color: textMain
                                                        }
                                                        Text {
                                                            anchors.horizontalCenter: parent.horizontalCenter
                                                            text: "Since"; font.pixelSize: 10; color: textSub
                                                        }
                                                    }
                                                }

                                                Item { width: 1; height: 6 }
                                            }
                                        }

                Rectangle { width: parent.width; height: 1; color: border_ }

                // ── Quick stats ───────────────────────────────────────────
                Item { width: parent.width; height: 14 }

                Text {
                    x: 18
                    text: "PROFILE"
                    font.pixelSize: 9
                    font.weight: Font.Bold
                    color: textSub
                    font.letterSpacing: 1.6
                }

                Item { width: parent.width; height: 8 }

                Repeater {
                    model: [
                        { icon: "⚧",  label: "Gender", value: profile.gender || "—" },
                        { icon: "📍", label: "City",   value: profile.city   || "—" },
                        { icon: "🎯", label: "Mode",   value: matchMode === "similar" ? "Find Similar" : "Find Opposite" }
                    ]
                    delegate: Item {
                        width: leftPanel.width
                        height: 52

                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 16
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12

                            Rectangle {
                                width: 32; height: 32; radius: 10
                                color: isDark ? "#2A1F42" : "#FFF0F5"
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    font.pixelSize: 14
                                }
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1
                                Text { text: modelData.label; font.pixelSize: 10; color: textSub }
                                Text { text: modelData.value; font.pixelSize: 13; font.weight: Font.Medium; color: textMain }
                            }
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 16
                            height: 1
                            color: border_
                            opacity: 0.7
                        }
                    }
                }

                Item { width: parent.width; height: 16 }
                Rectangle { width: parent.width; height: 1; color: border_ }
                Item { width: parent.width; height: 16 }

                // ── Match mode ────────────────────────────────────────────
                Text {
                    x: 18
                    text: "MATCH MODE"
                    font.pixelSize: 9
                    font.weight: Font.Bold
                    color: textSub
                    font.letterSpacing: 1.6
                }

                Item { width: parent.width; height: 10 }

                Row {
                    x: 18
                    width: parent.width - 36
                    spacing: 8

                    Repeater {
                        model: [
                            { mode: "similar",  icon: "🤝", label: "Similar"  },
                            { mode: "opposite", icon: "⚡", label: "Opposite" }
                        ]
                        delegate: Rectangle {
                            property bool active: matchMode === modelData.mode
                            width: (parent.width - 8) / 2
                            height: 52
                            radius: 13
                            color: active ? (isDark ? "#2D1040" : "#FFF0F5") : (isDark ? "#1E1535" : "#F4F2FC")
                            border.color: active ? pink : border_
                            border.width: active ? 2 : 1
                            Behavior on color { ColorAnimation { duration: 160 } }

                            Column {
                                anchors.centerIn: parent
                                spacing: 4
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.icon
                                    font.pixelSize: 16
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.label
                                    font.pixelSize: 11
                                    font.weight: active ? Font.DemiBold : Font.Normal
                                    color: active ? pink : textSub
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: myProfilePage.setMode(modelData.mode)
                            }
                        }
                    }
                }
            }
        }
    }

    // ════════════════════════════════════════════════════════════════════
    // RIGHT PANEL
    // ════════════════════════════════════════════════════════════════════
    Rectangle {
        id: rightPanel
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: leftPanel.right
        anchors.right: parent.right
        color: bg
        Behavior on color { ColorAnimation { duration: 260 } }

        // ── Page header ───────────────────────────────────────────────────
        Rectangle {
            id: pageHeader
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 68
            color: surface
            border.color: border_
            border.width: 1
            z: 10
            Behavior on color { ColorAnimation { duration: 260 } }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -8
                text: "My Profile"
                font.pixelSize: 22
                font.weight: Font.Bold
                color: textMain
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 10
                text: "Manage your info and personality"
                font.pixelSize: 12
                color: textSub
            }

            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                width: 136; height: 38; radius: 19
                color: editing ? (isDark ? "#251C3E" : "#F4F2FC") : pink
                border.color: editing ? border_ : "transparent"
                border.width: 1
                Behavior on color { ColorAnimation { duration: 150 } }

                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: editing ? "✕" : "✏"
                        font.pixelSize: 13
                        color: editing ? textSub : "white"
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: editing ? "Cancel" : "Edit Profile"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: editing ? textSub : "white"
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (editing) {
                            editing = false
                        } else {
                            myProfilePage.startEdit()
                        }
                    }
                }
            }
        }

        // ── Scrollable content ────────────────────────────────────────────
        ScrollView {
            anchors.top: pageHeader.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            clip: true

            Column {
                width: rightPanel.width
                spacing: 0
                topPadding: 20
                bottomPadding: 32

                // ── Status alerts ─────────────────────────────────────────
                Rectangle {
                    width: parent.width - 44
                    x: 22
                    height: pageError !== "" ? errTxt.implicitHeight + 18 : 0
                    visible: pageError !== ""
                    radius: 12
                    color: "#FEF2F2"
                    border.color: "#FECACA"
                    border.width: 1
                    clip: true
                    Behavior on height { NumberAnimation { duration: 200 } }

                    Text {
                        id: errTxt
                        anchors.centerIn: parent
                        text: "⚠  " + pageError
                        color: errColor
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                        width: parent.width - 24
                    }
                }

                Item {
                    width: parent.width
                    height: pageError !== "" ? 10 : 0
                    visible: pageError !== ""
                }

                Rectangle {
                    width: parent.width - 44
                    x: 22
                    height: statusMsg !== "" ? 42 : 0
                    visible: statusMsg !== ""
                    radius: 12
                    color: "#F0FDF4"
                    border.color: "#BBF7D0"
                    border.width: 1
                    clip: true
                    Behavior on height { NumberAnimation { duration: 200 } }

                    Text {
                        anchors.centerIn: parent
                        text: "✓  " + statusMsg
                        color: green
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }

                Item {
                    width: parent.width
                    height: statusMsg !== "" ? 10 : 0
                    visible: statusMsg !== ""
                }

                // ════════════════════════════════════════════════════════
                // BASIC INFO CARD
                // ════════════════════════════════════════════════════════
                Rectangle {
                    width: parent.width - 44
                    x: 22
                    radius: 18
                    color: surface
                    border.color: border_
                    border.width: 1
                    height: basicCol.implicitHeight + 40
                    Behavior on color { ColorAnimation { duration: 260 } }

                    Column {
                        id: basicCol
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 22
                        spacing: 16

                        // Card title row
                        Row {
                            spacing: 10
                            Rectangle {
                                width: 32; height: 32; radius: 10
                                color: isDark ? "#2A1040" : "#FFF0F5"
                                Text { anchors.centerIn: parent; text: "👤"; font.pixelSize: 15 }
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: "Basic Info"
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                color: textMain
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        Rectangle { width: parent.width; height: 1; color: border_ }

                        // Profile photo path (edit mode only)
                        Column {
                            width: parent.width
                            spacing: 6
                            visible: editing

                            Text {
                                text: "PROFILE PHOTO PATH"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: textSub
                                font.letterSpacing: 0.8
                            }

                            Rectangle {
                                width: parent.width
                                height: 44
                                radius: 10
                                color: fieldBg
                                border.color: imgField.activeFocus ? pink : border_
                                border.width: 1
                                Behavior on border.color { ColorAnimation { duration: 150 } }

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 8

                                    Text {
                                        text: "📁"
                                        font.pixelSize: 14
                                        color: textSub
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    TextField {
                                        id: imgField
                                        width: parent.width - 34
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: editImagePath
                                        placeholderText: "e.g. C:/Users/you/photo.jpg"
                                        placeholderTextColor: textSub
                                        background: Item {}
                                        color: textMain
                                        font.pixelSize: 13
                                        onTextChanged: editImagePath = text
                                    }
                                }
                            }
                        }

                        // Name + City row
                        Row {
                            width: parent.width
                            spacing: 14

                            // Display Name
                            Column {
                                width: (parent.width - 14) / 2
                                spacing: 6

                                Text {
                                    text: "DISPLAY NAME"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: textSub
                                    font.letterSpacing: 0.8
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 44
                                    radius: 10
                                    color: editing ? fieldBg : (isDark ? "#1A1235" : "#F9F8FF")
                                    border.color: editing ? border_ : "transparent"
                                    border.width: 1

                                    TextField {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        text: editing ? editDisplayName : (profile.display_name || "")
                                        readOnly: !editing
                                        background: Item {}
                                        color: textMain
                                        font.pixelSize: 13
                                        placeholderTextColor: textSub
                                        onTextChanged: if (editing) editDisplayName = text
                                    }
                                }
                            }
                            // City
                            Column {
                                width: (parent.width - 14) / 2
                                spacing: 6

                                Text {
                                    text: "CITY"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: textSub
                                    font.letterSpacing: 0.8
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 44
                                    radius: 10
                                    color: editing ? fieldBg : (isDark ? "#1A1235" : "#F9F8FF")
                                    border.color: editing ? border_ : "transparent"
                                    border.width: 1

                                    TextField {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        text: editing ? editCity : (profile.city || "")
                                        readOnly: !editing
                                        background: Item {}
                                        color: textMain
                                        font.pixelSize: 13
                                        placeholderTextColor: textSub
                                        onTextChanged: if (editing) editCity = text
                                    }
                                }
                            }
                        }

                        // Age + Gender row
                        Row {
                            width: parent.width
                            spacing: 14

                            // Age
                            Column {
                                width: (parent.width - 14) / 2
                                spacing: 6

                                Text {
                                    text: "AGE"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: textSub
                                    font.letterSpacing: 0.8
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 44
                                    radius: 10
                                    color: fieldBg
                                    border.color: border_
                                    border.width: 1

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 20

                                        Rectangle {
                                            width: 26; height: 26; radius: 13
                                            color: isDark ? "#2A1F42" : "#EDE8FF"
                                            visible: editing
                                            Text {
                                                anchors.centerIn: parent
                                                text: "−"
                                                font.pixelSize: 16
                                                font.weight: Font.Bold
                                                color: textMain
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: if (editAge > 18) editAge--
                                            }
                                        }

                                        Text {
                                            text: editing ? editAge : (profile.age || 25)
                                            font.pixelSize: 16
                                            font.weight: Font.Bold
                                            color: textMain
                                            anchors.verticalCenter: parent.verticalCenter
                                        }

                                        Rectangle {
                                            width: 26; height: 26; radius: 13
                                            color: isDark ? "#2A1F42" : "#EDE8FF"
                                            visible: editing
                                            Text {
                                                anchors.centerIn: parent
                                                text: "+"
                                                font.pixelSize: 16
                                                font.weight: Font.Bold
                                                color: textMain
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: if (editAge < 99) editAge++
                                            }
                                        }
                                    }
                                }
                            }

                            // Gender
                            Column {
                                width: (parent.width - 14) / 2
                                spacing: 6

                                Text {
                                    text: "GENDER"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: textSub
                                    font.letterSpacing: 0.8
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 44
                                    radius: 10
                                    color: fieldBg
                                    border.color: border_
                                    border.width: 1

                                    ComboBox {
                                        anchors.fill: parent
                                        anchors.leftMargin: 4
                                        anchors.rightMargin: 4
                                        model: ["Male", "Female", "Non-binary", "Other"]
                                        enabled: editing
                                        currentIndex: {
                                            var g = editing ? editGender : (profile.gender || "Male")
                                            var idx = model.indexOf(g)
                                            return idx >= 0 ? idx : 0
                                        }
                                        onCurrentTextChanged: if (editing) editGender = currentText

                                        background: Item {}
                                        contentItem: Text {
                                            leftPadding: 8
                                            text: parent.displayText
                                            font.pixelSize: 13
                                            color: textMain
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                    }
                                }
                            }
                        }

                        // Bio
                        Column {
                            width: parent.width
                            spacing: 6

                            Text {
                                text: "BIO"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: textSub
                                font.letterSpacing: 0.8
                            }

                            Rectangle {
                                width: parent.width
                                height: 90
                                radius: 10
                                color: fieldBg
                                border.color: bioArea.activeFocus ? pink : border_
                                border.width: 1
                                Behavior on border.color { ColorAnimation { duration: 150 } }

                                TextArea {
                                    id: bioArea
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    text: editing ? editBio : (profile.bio || "")
                                    readOnly: !editing
                                    wrapMode: TextArea.Wrap
                                    background: Item {}
                                    color: textMain
                                    font.pixelSize: 13
                                    placeholderText: "Tell people about yourself…"
                                    placeholderTextColor: textSub
                                    onTextChanged: if (editing) editBio = text
                                }
                            }
                        }

                        // Not looking for
                        Column {
                            width: parent.width
                            spacing: 6

                            Text {
                                text: "NOT LOOKING FOR (optional)"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: textSub
                                font.letterSpacing: 0.8
                            }

                            Rectangle {
                                width: parent.width
                                height: 70
                                radius: 10
                                color: fieldBg
                                border.color: border_
                                border.width: 1

                                TextArea {
                                    id: notLookingField
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: charCount.top
                                    anchors.margins: 8
                                    placeholderText: "e.g. Not looking for something casual."
                                    placeholderTextColor: textSub
                                    wrapMode: TextArea.Wrap
                                    font.pixelSize: 13
                                    color: textMain
                                    background: null
                                    text: {
                                        try { return profileManager.getNotLookingFor(authManager.currentUserId) }
                                        catch(e) { return "" }
                                    }
                                    onTextChanged: {
                                        if (text.length > 120) {
                                            text = text.substring(0, 120)
                                        } else {
                                            try { profileManager.setNotLookingFor(authManager.currentUserId, text) }
                                            catch(e) {}
                                        }
                                    }
                                }

                                Text {
                                    id: charCount
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.margins: 6
                                    text: notLookingField.text.length + "/120"
                                    font.pixelSize: 10
                                    color: textSub
                                }
                            }
                        }

                        // Save / Cancel buttons (edit mode only)
                        Row {
                            width: parent.width
                            spacing: 10
                            visible: editing
                            topPadding: 4

                            Rectangle {
                                width: (parent.width - 10) / 2
                                height: 46
                                radius: 13
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: pink }
                                    GradientStop { position: 1; color: pinkLight }
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: "Save Changes"
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    color: "white"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: myProfilePage.saveProfile()
                                }
                            }

                            Rectangle {
                                width: (parent.width - 10) / 2
                                height: 46
                                radius: 13
                                color: isDark ? "#1E1535" : "#F4F2FC"
                                border.color: border_
                                border.width: 1
                                Text {
                                    anchors.centerIn: parent
                                    text: "Cancel"
                                    font.pixelSize: 14
                                    color: textSub
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: editing = false
                                }
                            }
                        }
                    }
                }

                Item { width: parent.width; height: 18 }

                // ════════════════════════════════════════════════════════
                // PERSONALITY TRAITS CARD
                // ════════════════════════════════════════════════════════
                Rectangle {
                    width: parent.width - 44
                    x: 22
                    radius: 18
                    color: surface
                    border.color: border_
                    border.width: 1
                    height: traitsCol.implicitHeight + 40
                    Behavior on color { ColorAnimation { duration: 260 } }

                    Column {
                        id: traitsCol
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 22
                        spacing: 14

                        // Card title row
                        Row {
                            width: parent.width

                            Row {
                                spacing: 10
                                anchors.verticalCenter: parent.verticalCenter
                                Rectangle {
                                    width: 32; height: 32; radius: 10
                                    color: isDark ? "#2A1040" : "#FFF0F5"
                                    Text { anchors.centerIn: parent; text: "✨"; font.pixelSize: 15 }
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    text: "Personality Traits"
                                    font.pixelSize: 15
                                    font.weight: Font.Bold
                                    color: textMain
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            Item { width: parent.width - editTraitsBtn.width - 160; height: 1 }

                            Rectangle {
                                id: editTraitsBtn
                                width: 96; height: 32; radius: 16
                                color: editingTraits ? (isDark ? "#1E1535" : "#F4F2FC") : (isDark ? "#2A1040" : "#FFF0F5")
                                border.color: editingTraits ? border_ : (pink + "80")
                                border.width: 1
                                anchors.verticalCenter: parent.verticalCenter
                                Behavior on color { ColorAnimation { duration: 150 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: editingTraits ? "Cancel" : "Edit Traits"
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: editingTraits ? textSub : pink
                                }
                                MouseArea {
                                                                    anchors.fill: parent
                                                                    cursorShape: Qt.PointingHandCursor
                                                                    onClicked: {
                                                                        var nav = typeof mainStackView !== "undefined" ? mainStackView : null
                                                                        if (nav) nav.push("qrc:/qml/TraitQuizPage.qml", {
                                                                            userId: authManager.currentUserId,
                                                                            stackView: nav
                                                                        })
                                                                    }
                                                                }
                            }
                        }

                        Rectangle { width: parent.width; height: 1; color: border_ }

                        // Trait sliders
                        Repeater {
                            model: [
                                { key: "introvertness", label: "Introvertness"   },
                                { key: "adventurous",   label: "Adventurous"     },
                                { key: "career",        label: "Career Focus"    },
                                { key: "tech",          label: "Tech Enthusiasm" },
                                { key: "sports",        label: "Sports"          },
                                { key: "arts",          label: "Arts"            },
                                { key: "travel",        label: "Travel"          }
                            ]
                            delegate: Column {
                                width: traitsCol.width
                                spacing: 6

                                Row {
                                    width: parent.width

                                    Text {
                                        text: modelData.label
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: textMain
                                        width: parent.width - valLabel.width - 8
                                    }
                                    Text {
                                        id: valLabel
                                        text: traitValue(modelData.key) + "%"
                                        font.pixelSize: 13
                                        font.weight: Font.Bold
                                        color: {
                                            var v = traitValue(modelData.key)
                                            return v >= 70 ? pink : v >= 40 ? accent : textSub
                                        }
                                    }
                                }

                                // Slider track + handle drawn manually for reliability
                                Item {
                                    id: sliderItem
                                    width: parent.width
                                    height: 24

                                    property real ratio: traitValue(modelData.key) / 100.0

                                    // Track background
                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: 6
                                        radius: 3
                                        color: isDark ? "#2E2450" : "#E4E0F4"

                                        // Filled portion
                                        Rectangle {
                                            width: parent.width * sliderItem.ratio
                                            height: parent.height
                                            radius: 3
                                            gradient: Gradient {
                                                orientation: Gradient.Horizontal
                                                GradientStop { position: 0; color: accent }
                                                GradientStop { position: 1; color: pink }
                                            }
                                            Behavior on width { NumberAnimation { duration: 120 } }
                                        }
                                    }

                                    // Handle
                                    Rectangle {
                                        width: editingTraits ? 20 : 14
                                        height: editingTraits ? 20 : 14
                                        radius: width / 2
                                        color: editingTraits ? pink : (isDark ? "#4A3D72" : "#C8C0E0")
                                        border.color: surface
                                        border.width: 2
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: Math.max(0, Math.min(
                                               parent.width - width,
                                               parent.width * sliderItem.ratio - width / 2
                                           ))
                                        Behavior on width  { NumberAnimation { duration: 150 } }
                                        Behavior on height { NumberAnimation { duration: 150 } }
                                        Behavior on color  { ColorAnimation  { duration: 150 } }
                                    }

                                    // Drag interaction
                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: editingTraits
                                        cursorShape: editingTraits ? Qt.SizeHorCursor : Qt.ArrowCursor
                                        onPressed: function(mouse) {
                                            var v = Math.round(Math.max(0, Math.min(100, (mouse.x / width) * 100)))
                                            myProfilePage.setTrait(modelData.key, v)
                                        }
                                        onPositionChanged: function(mouse) {
                                            var v = Math.round(Math.max(0, Math.min(100, (mouse.x / width) * 100)))
                                            myProfilePage.setTrait(modelData.key, v)
                                        }
                                    }
                                }
                            }
                        }

                        // Save traits button
                        Rectangle {
                            width: parent.width
                            height: 46
                            radius: 13
                            visible: editingTraits
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: accent }
                                GradientStop { position: 1; color: "#9B7DE8" }
                            }
                            Text {
                                anchors.centerIn: parent
                                text: "Save Traits"
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                color: "white"
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: myProfilePage.saveTraits()
                            }
                        }
                    }
                }

                Item { width: parent.width; height: 28 }
            }
        }
    }

    // ── Logic ──────────────────────────────────────────────────────────────
    function traitValue(key) {
        return traits[key] !== undefined ? traits[key] : 50
    }

    function setTrait(key, value) {
        var t = {}
        for (var k in traits) t[k] = traits[k]
        t[key] = Math.round(value)
        traits = t
    }

    function loadAll() {
        var uid = authManager.currentUserId
        profile   = profileManager.getProfile(uid)
        traits    = profileManager.getTraits(uid)
        matchMode = profileManager.getMatchMode(uid)
    }

    function startEdit() {
        editDisplayName = profile.display_name || ""
        editBio         = profile.bio          || ""
        editCity        = profile.city         || ""
        editAge         = profile.age          || 25
        editGender      = profile.gender       || "Male"
        editImagePath   = profile.image_path   || ""
        editing   = true
        pageError = ""
        statusMsg = ""
    }

    function saveProfile() {
        if (editDisplayName.trim() === "") {
            pageError = "Display name cannot be empty"
            return
        }
        if (editCity.trim() === "") {
            pageError = "City cannot be empty"
            return
        }

        var rawPath = editImagePath
        if (rawPath.startsWith("file:///")) {
            rawPath = rawPath.substring(8)
        } else if (rawPath.startsWith("file://")) {
            rawPath = rawPath.substring(7)
        }

        var data = {
            display_name: editDisplayName.trim(),
            age:          editAge,
            gender:       editGender,
            bio:          editBio,
            image_path:   rawPath,
            city:         editCity.trim(),
            latitude:     profile.latitude  || 0,
            longitude:    profile.longitude || 0
        }

        if (profileManager.saveProfile(authManager.currentUserId, data)) {
            editing   = false
            statusMsg = "Profile saved"
            pageError = ""
            loadAll()
        } else {
            pageError = "Failed to save — please try again"
        }
    }

    function saveTraits() {
        if (profileManager.saveTraits(authManager.currentUserId, traits)) {
            editingTraits = false
            statusMsg     = "Traits saved"
            pageError     = ""
        } else {
            pageError = "Failed to save traits"
        }
    }

    function setMode(mode) {
        if (profileManager.setMatchMode(authManager.currentUserId, mode)) {
            matchMode = mode
            matchEngine.refreshMatches(authManager.currentUserId)
            statusMsg = "Match mode updated to " + mode
        } else {
            pageError = "Failed to update match mode"
        }
    }

    Component.onCompleted: loadAll()
}
