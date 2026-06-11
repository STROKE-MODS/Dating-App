import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import QtQuick.Dialogs

Rectangle {
    id: registerPage
    anchors.fill: parent

    required property StackView stackView

    // ── Palette ──────────────────────────────────────────────────────────
    readonly property color pink:      "#E8375A"
    readonly property color pinkLight: "#FF6B8A"
    readonly property color dark:      "#1A1A2E"
    readonly property color sub:       "#6B7280"
    readonly property color surface:   "#FFFFFF"
    readonly property color errColor:  "#EF4444"
    readonly property color amber:     "#F59E0B"

    // ── State ────────────────────────────────────────────────────────────
    property int    currentStep:  1
    property int    totalSteps:   5        // 1=account 2=about 3=photo 4=quiz 5=mode
    property string errorMessage: ""
    property bool   isLoading:    false
    property bool   passwordVisible: false

    // User data
    property string regUsername:  ""
    property string regPassword:  ""
    property string displayName:  ""
    property int    age:          25
    property string gender:       "Male"
    property string city:         ""
    property string bio:          ""
    property string imagePath:    ""
    property string matchMode:    "similar"

    // Traits (0-100)
    property int introvertness: 50
    property int adventurous:   50
    property int career:        50
    property int tech:          50
    property int sports:        50
    property int arts:          50
    property int travel:        50

    // Quiz answers — one per trait question
    property var quizAnswers: ({})
    property int quizIndex:   0

    // ── Quiz questions — each maps to a trait ────────────────────────────
    readonly property var quizQuestions: [
        {
            trait: "introvertness",
            emoji: "🐱",
            question: "It's Friday evening. What sounds most like you?",
            answers: [
                { text: "Cozy night in with a book or show 🛋", value: 85 },
                { text: "Small dinner with close friends 🍝",    value: 60 },
                { text: "Out exploring the city 🌆",             value: 35 },
                { text: "Big party, the more the merrier! 🎉",   value: 15 }
            ]
        },
        {
            trait: "adventurous",
            emoji: "🐶",
            question: "A friend offers you a last-minute trip abroad. You…",
            answers: [
                { text: "Already packing! Let's go! ✈️",          value: 95 },
                { text: "Sure, if I can plan a little first 📋",   value: 65 },
                { text: "Maybe next time, I need notice 😅",       value: 35 },
                { text: "No thanks, I like my routine 🏠",         value: 10 }
            ]
        },
        {
            trait: "career",
            emoji: "🦊",
            question: "How would your friends describe your work ethic?",
            answers: [
                { text: "Total workaholic — always hustling 💼",   value: 95 },
                { text: "Ambitious but I know when to stop 📈",    value: 70 },
                { text: "Work to live, not live to work 🌴",       value: 35 },
                { text: "Career? I follow my heart 🎨",            value: 15 }
            ]
        },
        {
            trait: "tech",
            emoji: "🐼",
            question: "New gadget just dropped. What do you do?",
            answers: [
                { text: "Pre-ordered it weeks ago 🤓",             value: 95 },
                { text: "Research it thoroughly then buy 🔍",      value: 70 },
                { text: "Wait for reviews from others 👀",         value: 40 },
                { text: "Tech isn't really my thing 🌿",           value: 10 }
            ]
        },
        {
            trait: "sports",
            emoji: "🐨",
            question: "Your ideal Sunday morning looks like…",
            answers: [
                { text: "Morning run or gym session 🏃",           value: 95 },
                { text: "Casual bike ride or yoga 🚴",             value: 65 },
                { text: "A slow walk in the park 🌳",              value: 35 },
                { text: "Still in bed, no shame 😴",               value: 10 }
            ]
        },
        {
            trait: "arts",
            emoji: "🦋",
            question: "At a museum, you spend most time at…",
            answers: [
                { text: "Every exhibit — I lose track of time 🎭", value: 95 },
                { text: "The highlights and gift shop 🎁",         value: 60 },
                { text: "I only went for the outing 😄",           value: 30 },
                { text: "Museums aren't really my vibe 🏈",        value: 10 }
            ]
        },
        {
            trait: "travel",
            emoji: "🐸",
            question: "How often do you travel or want to travel?",
            answers: [
                { text: "Every chance I get — new place always! 🌍", value: 95 },
                { text: "A few trips a year is perfect ✈️",          value: 65 },
                { text: "Occasionally, when I save up 💰",           value: 35 },
                { text: "I love home — travel stresses me 🏡",       value: 10 }
            ]
        }
    ]

    // ── Background ───────────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#FFF0F3" }
            GradientStop { position: 1.0; color: "#FFFFFF" }
        }
    }

    // Floating hearts bg
    Repeater {
        model: 8
        delegate: Text {
            property real rx: Math.random()
            property real ry: Math.random() * 0.8
            property real rsz: 14 + Math.random() * 16
            property real rdur: 3000 + Math.random() * 2000
            property real rdly: Math.random() * 2000
            x: rx * registerPage.width; y: ry * registerPage.height
            text: "♥"; font.pixelSize: rsz; color: "#FFB3C6"; opacity: 0
            SequentialAnimation on opacity {
                loops: Animation.Infinite
                PauseAnimation { duration: rdly }
                NumberAnimation { to: 0.3; duration: rdur * 0.4; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0;   duration: rdur * 0.6; easing.type: Easing.InOutSine }
            }
            SequentialAnimation on y {
                loops: Animation.Infinite
                PauseAnimation { duration: rdly }
                NumberAnimation { to: y - 40; duration: rdur; easing.type: Easing.InOutSine }
                NumberAnimation { to: y;       duration: rdur; easing.type: Easing.InOutSine }
            }
        }
    }

    // ── Main card ────────────────────────────────────────────────────────
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(520, registerPage.width - 40)
        height: Math.min(680, registerPage.height - 40)
        radius: 24
        color: surface

        // Shadow
        Rectangle {
            anchors.fill: parent; anchors.margins: -1
            radius: parent.radius + 1
            color: "transparent"
            border.color: "#F0E0E8"; border.width: 1
            z: -1
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 32
            spacing: 0

            // ── Header row ───────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true

                // Back button
                Rectangle {
                    width: 36; height: 36; radius: 10
                    color: "#F3F4F6"
                    visible: currentStep > 1

                    Text { anchors.centerIn: parent; text: "←"; font.pixelSize: 18; color: "#374151" }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            registerPage.errorMessage = ""
                            if (currentStep === 4) quizIndex = 0
                            currentStep--
                        }
                    }
                }

                // Back to login (step 1 only)
                Rectangle {
                    width: 36; height: 36; radius: 10
                    color: "#F3F4F6"
                    visible: currentStep === 1

                    Text { anchors.centerIn: parent; text: "←"; font.pixelSize: 18; color: "#374151" }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: registerPage.stackView.pop()
                    }
                }

                Item { Layout.fillWidth: true }

                // Step pills
                Row {
                    spacing: 6
                    Repeater {
                        model: totalSteps
                        delegate: Rectangle {
                            width: currentStep === index + 1 ? 24 : 8
                            height: 8; radius: 4
                            color: index + 1 <= currentStep ? pink : "#F3D0D7"
                            Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                    }
                }
            }

            Item { height: 20 }

            // ── Step pages ───────────────────────────────────────────────
            StackLayout {
                id: stepStack
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: currentStep - 1

                // ── STEP 1: Account ───────────────────────────────────────
                ScrollView {
                    clip: true
                    ColumnLayout {
                        width: stepStack.width
                        spacing: 16

                        // Title
                        Column {
                            spacing: 6
                            Text { text: "Create Account ✨"; font.pixelSize: 24; font.weight: Font.Bold; color: dark }
                            Text { text: "Let's get you started"; font.pixelSize: 14; color: sub }
                        }

                        // Error
                        Rectangle {
                            Layout.fillWidth: true
                            height: errorMessage !== "" ? errText.height + 16 : 0
                            visible: height > 0; radius: 8
                            color: "#FFF1F2"; border.color: "#FECDD3"; border.width: 1
                            Behavior on height { NumberAnimation { duration: 180 } }
                            Text {
                                id: errText
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                                anchors.margins: 12
                                text: errorMessage; color: errColor; font.pixelSize: 13
                                wrapMode: Text.WordWrap
                            }
                        }

                        // Fields
                        Repeater {
                            model: [
                                { label: "Username *",        key: "user", placeholder: "Choose a unique username",  icon: "👤", pw: false },
                                { label: "Password *",        key: "pass", placeholder: "Min 6 characters",          icon: "🔒", pw: true  },
                                { label: "Display Name *",    key: "name", placeholder: "How others will see you",   icon: "✨", pw: false },
                                { label: "City *",            key: "city", placeholder: "Your city",                 icon: "📍", pw: false }
                            ]
                            delegate: ColumnLayout {
                                Layout.fillWidth: true; spacing: 6
                                Text { text: modelData.label; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.5 }
                                Rectangle {
                                    Layout.fillWidth: true; height: 48; radius: 10
                                    color: "#F8F9FA"
                                    border.color: stepField.activeFocus ? pink : "#E5E7EB"; border.width: 1
                                    Behavior on border.color { ColorAnimation { duration: 150 } }
                                    Row {
                                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                                        spacing: 10
                                        Text { text: modelData.icon; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                                        TextField {
                                            id: stepField
                                            width: parent.width - 30
                                            anchors.verticalCenter: parent.verticalCenter
                                            placeholderText: modelData.placeholder
                                            placeholderTextColor: "#9CA3AF"
                                            background: Item {}
                                            color: dark; font.pixelSize: 14
                                            echoMode: modelData.pw && !registerPage.passwordVisible
                                                      ? TextInput.Password : TextInput.Normal
                                            onTextChanged: {
                                                registerPage.errorMessage = ""
                                                if (modelData.key === "user") registerPage.regUsername = text
                                                else if (modelData.key === "pass") registerPage.regPassword = text
                                                else if (modelData.key === "name") registerPage.displayName = text
                                                else if (modelData.key === "city") registerPage.city = text
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Age + Gender row
                        RowLayout {
                            Layout.fillWidth: true; spacing: 12
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 6
                                Text { text: "AGE"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.5 }
                                SpinBox {
                                    from: 18; to: 99; value: registerPage.age
                                    onValueChanged: registerPage.age = value
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 6
                                Text { text: "GENDER"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.5 }
                                ComboBox {
                                    Layout.fillWidth: true
                                    model: ["Male","Female","Non-binary","Other","Prefer not to say"]
                                    onCurrentTextChanged: registerPage.gender = currentText
                                }
                            }
                        }
                    }
                }

                // ── STEP 2: About you ─────────────────────────────────────
                ScrollView {
                    clip: true
                    ColumnLayout {
                        width: stepStack.width
                        spacing: 16

                        Column {
                            spacing: 6
                            Text { text: "About You 💭"; font.pixelSize: 24; font.weight: Font.Bold; color: dark }
                            Text { text: "Tell potential matches who you are"; font.pixelSize: 14; color: sub }
                        }

                        Text { text: "BIO"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.5 }
                        Rectangle {
                            Layout.fillWidth: true; height: 120; radius: 10
                            color: "#F8F9FA"
                            border.color: bioArea.activeFocus ? pink : "#E5E7EB"; border.width: 1
                            Behavior on border.color { ColorAnimation { duration: 150 } }

                            TextArea {
                                id: bioArea
                                anchors.fill: parent; anchors.margins: 12
                                placeholderText: "Share a bit about yourself, your hobbies, what you're looking for…"
                                placeholderTextColor: "#9CA3AF"
                                wrapMode: TextArea.Wrap; background: Item {}
                                color: dark; font.pixelSize: 14
                                onTextChanged: {
                                    if (text.length > 300) bioArea.text = text.substring(0, 300)
                                    registerPage.bio = bioArea.text
                                }
                            }
                            Text {
                                anchors.right: parent.right; anchors.bottom: parent.bottom
                                anchors.margins: 8
                                text: bioArea.length + "/300"
                                font.pixelSize: 11; color: sub
                            }
                        }

                        // Phone number
                        Text { text: "PHONE (optional)"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.5 }
                        Rectangle {
                            Layout.fillWidth: true; height: 48; radius: 10
                            color: "#F8F9FA"; border.color: phoneField.activeFocus ? pink : "#E5E7EB"; border.width: 1
                            Behavior on border.color { ColorAnimation { duration: 150 } }
                            Row {
                                anchors { fill: parent; leftMargin: 14 }
                                spacing: 10
                                Text { text: "📱"; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                                TextField {
                                    id: phoneField
                                    width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter
                                    placeholderText: "+1 234 567 8900"
                                    placeholderTextColor: "#9CA3AF"; background: Item {}
                                    color: dark; font.pixelSize: 14
                                }
                            }
                        }

                        // Instagram handle
                        Text { text: "INSTAGRAM (optional)"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.5 }
                        Rectangle {
                            Layout.fillWidth: true; height: 48; radius: 10
                            color: "#F8F9FA"; border.color: igField.activeFocus ? pink : "#E5E7EB"; border.width: 1
                            Behavior on border.color { ColorAnimation { duration: 150 } }
                            Row {
                                anchors { fill: parent; leftMargin: 14 }
                                spacing: 10
                                Text { text: "📸"; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                                TextField {
                                    id: igField
                                    width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter
                                    placeholderText: "@yourhandle"
                                    placeholderTextColor: "#9CA3AF"; background: Item {}
                                    color: dark; font.pixelSize: 14
                                }
                            }
                        }

                        // Relationship goal
                        Text { text: "LOOKING FOR"; font.pixelSize: 11; font.weight: Font.Medium; color: sub; font.letterSpacing: 0.5 }
                        Flow {
                            Layout.fillWidth: true; spacing: 8
                            property string selected: "Relationship"
                            Repeater {
                                model: ["Relationship","Friendship","Casual","Not sure yet"]
                                delegate: Rectangle {
                                    property bool sel: parent.selected === modelData
                                    width: lbl.width + 24; height: 34; radius: 17
                                    color: sel ? "#FFF0F3" : "#F3F4F6"
                                    border.color: sel ? pink : "transparent"; border.width: sel ? 2 : 0
                                    Text {
                                        id: lbl; anchors.centerIn: parent
                                        text: modelData; font.pixelSize: 13
                                        color: sel ? pink : sub
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: parent.parent.selected = modelData
                                    }
                                }
                            }
                        }
                    }
                }

                // ── STEP 3: Photo ─────────────────────────────────────────
                ColumnLayout {
                    spacing: 20

                    Column {
                        spacing: 6
                        Text { text: "Your Photo 📸"; font.pixelSize: 24; font.weight: Font.Bold; color: dark }
                        Text { text: "Profiles with photos get 10x more matches"; font.pixelSize: 14; color: sub }
                    }

                    // Photo picker area
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 200; height: 200; radius: 100
                        color: registerPage.imagePath !== "" ? "transparent" : "#FFF0F3"
                        border.color: pink; border.width: 3

                        // Image preview
                        Image {
                            id: photoPreview
                            anchors.fill: parent
                            anchors.margins: 3
                            source: registerPage.imagePath !== ""
                                    ? (registerPage.imagePath.startsWith("file:") ? registerPage.imagePath : "file:///" + registerPage.imagePath)
                                    : ""
                            fillMode: Image.PreserveAspectCrop
                            visible: registerPage.imagePath !== ""
                            layer.enabled: true
                            // Circular clip via layer
                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                visible: false
                            }
                        }

                        // Placeholder
                        Column {
                            anchors.centerIn: parent
                            spacing: 12
                            visible: registerPage.imagePath === ""

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "📷"; font.pixelSize: 56
                                SequentialAnimation on scale {
                                    loops: Animation.Infinite
                                    NumberAnimation { to: 1.08; duration: 900; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1.0;  duration: 900; easing.type: Easing.InOutSine }
                                }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Tap to upload"; font.pixelSize: 13; color: pink
                            }
                        }

                        // Change photo badge
                        Rectangle {
                            visible: registerPage.imagePath !== ""
                            anchors.right: parent.right; anchors.bottom: parent.bottom
                            anchors.margins: 8
                            width: 44; height: 44; radius: 22
                            color: pink; border.color: surface; border.width: 3
                            Text { anchors.centerIn: parent; text: "✏"; font.pixelSize: 18; color: "#FFF" }
                        }

                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: photoDialog.open()
                        }
                    }

                    // Tips
                    Rectangle {
                        Layout.fillWidth: true; radius: 12
                        color: "#FFF0F3"; border.color: "#FFD6E0"
                        implicitHeight: tipsCol.implicitHeight + 20

                        Column {
                            id: tipsCol
                            anchors { fill: parent; margins: 14 }
                            spacing: 8
                            Text { text: "📌 Photo tips"; font.pixelSize: 13; font.weight: Font.DemiBold; color: dark }
                            Repeater {
                                model: ["Clear face photo works best","Natural lighting looks great","Smile — it helps! 😊"]
                                delegate: Row {
                                    spacing: 8
                                    Text { text: "·"; color: pink; font.pixelSize: 14 }
                                    Text { text: modelData; font.pixelSize: 13; color: sub }
                                }
                            }
                        }
                    }

                    // Skip option
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Skip for now"
                        font.pixelSize: 13; color: sub
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: currentStep++
                        }
                    }
                }

                // ── STEP 4: Personality Quiz — FUN VERSION 🎉 ────────────────
                Item {
                    clip: true

                    // ── confetti particles burst on answer ────────────────
                    property int confettiBurst: 0
                    id: quizStep

                    Repeater {
                        model: 14
                        delegate: Rectangle {
                            id: confettiDot
                            property real angle: (index / 14) * Math.PI * 2
                            property real dist: 55 + Math.random() * 50
                            property string dotColor: ["#E8375A","#FFC0CB","#FFD700","#7C5CBF","#00D4AA","#FF6B8A"][index % 6]
                            width: 7 + (index % 3) * 3; height: width; radius: index % 2 === 0 ? width/2 : 2
                            color: dotColor
                            opacity: 0
                            x: quizStep.width / 2; y: quizStep.height * 0.28

                            ParallelAnimation {
                                id: confettiPop
                                NumberAnimation { target: confettiDot; property: "x"; to: quizStep.width/2 + Math.cos(confettiDot.angle)*confettiDot.dist; duration: 500; easing.type: Easing.OutCubic }
                                NumberAnimation { target: confettiDot; property: "y"; to: quizStep.height*0.28 + Math.sin(confettiDot.angle)*confettiDot.dist*0.6; duration: 500; easing.type: Easing.OutCubic }
                                SequentialAnimation {
                                    NumberAnimation { target: confettiDot; property: "opacity"; to: 1; duration: 80 }
                                    NumberAnimation { target: confettiDot; property: "opacity"; to: 0; duration: 400; easing.type: Easing.InCubic }
                                }
                                NumberAnimation { target: confettiDot; property: "rotation"; to: 360 * (index % 2 === 0 ? 1 : -1); duration: 500 }
                            }

                            Connections {
                                target: quizStep
                                function onConfettiBurstChanged() { confettiPop.start() }
                            }
                        }
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 0

                        // ── Fun header with streak counter ────────────────
                        RowLayout {
                            Layout.fillWidth: true

                            Column {
                                spacing: 3
                                Text {
                                    text: "Vibe Check! ✨"
                                    font.pixelSize: 22; font.weight: Font.Black; color: dark
                                    font.letterSpacing: -0.5
                                }
                                Text {
                                    text: quizIndex === 0 ? "Let's see who you really are 👀"
                                        : quizIndex < 3   ? "Ooh interesting... keep going 🔥"
                                        : quizIndex < 5   ? "Almost there, you're doing great! 💪"
                                        :                   "Last ones! You got this! 🚀"
                                    font.pixelSize: 12; color: sub

                                    Behavior on text { }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            // Question counter bubble
                            Rectangle {
                                width: 46; height: 46; radius: 23
                                color: pink

                                Column {
                                    anchors.centerIn: parent; spacing: 0
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: quizIndex + 1
                                        font.pixelSize: 17; font.weight: Font.Black; color: "white"
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "/" + quizQuestions.length
                                        font.pixelSize: 9; color: "#FFCCDD"
                                    }
                                }

                                SequentialAnimation on scale {
                                    id: counterPop
                                    running: false
                                    NumberAnimation { to: 1.35; duration: 100; easing.type: Easing.OutBack }
                                    NumberAnimation { to: 1.0;  duration: 200; easing.type: Easing.OutElastic }
                                }
                            }
                        }

                        Item { height: 10 }

                        // ── Progress bar — fun segmented style ────────────
                        Row {
                            Layout.fillWidth: true
                            spacing: 4
                            Repeater {
                                model: quizQuestions.length
                                delegate: Rectangle {
                                    width: (quizStep.width - (quizQuestions.length - 1) * 4) / quizQuestions.length
                                    height: 6; radius: 3
                                    color: index < quizIndex ? pink : index === quizIndex ? pinkLight : "#F3D0D7"
                                    Behavior on color { ColorAnimation { duration: 250 } }

                                    // filled segment bounce
                                    SequentialAnimation on scale {
                                        running: index === quizIndex - 1
                                        NumberAnimation { to: 1.15; duration: 100 }
                                        NumberAnimation { to: 1.0;  duration: 150; easing.type: Easing.OutElastic }
                                    }
                                }
                            }
                        }

                        Item { height: 14 }

                        // ── Question card ─────────────────────────────────
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 20
                            color: "#FFF5F8"
                            border.color: "#FFD6E3"; border.width: 1.5

                            Column {
                                anchors { fill: parent; margins: 18 }
                                spacing: 12

                                // Mascot emoji — bouncy + wiggle
                                Item {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 80; height: 80

                                    Text {
                                        id: mascotEmoji
                                        anchors.centerIn: parent
                                        text: quizIndex < quizQuestions.length ? quizQuestions[quizIndex].emoji : "🐱"
                                        font.pixelSize: 58

                                        // Bounce in on question change
                                        SequentialAnimation on y {
                                            id: mascotBounce
                                            running: false
                                            NumberAnimation { to: -14; duration: 160; easing.type: Easing.OutCubic }
                                            NumberAnimation { to: 0;   duration: 280; easing.type: Easing.OutBounce }
                                        }

                                        // Idle float
                                        SequentialAnimation on y {
                                            loops: Animation.Infinite
                                            running: true
                                            NumberAnimation { to: -6; duration: 1200; easing.type: Easing.InOutSine }
                                            NumberAnimation { to: 0;  duration: 1200; easing.type: Easing.InOutSine }
                                        }

                                        // Wiggle on answer
                                        SequentialAnimation on rotation {
                                            id: mascotWiggle
                                            running: false
                                            NumberAnimation { to:  12; duration: 80  }
                                            NumberAnimation { to: -12; duration: 80  }
                                            NumberAnimation { to:   8; duration: 60  }
                                            NumberAnimation { to:  -8; duration: 60  }
                                            NumberAnimation { to:   0; duration: 80  }
                                        }

                                        NumberAnimation on opacity {
                                            id: emojiAnim
                                            from: 0; to: 1; duration: 350
                                            easing.type: Easing.OutCubic
                                            running: false
                                        }
                                    }
                                }

                                // Question text with slide-in
                                Text {
                                    id: questionText
                                    width: parent.width
                                    text: quizIndex < quizQuestions.length ? quizQuestions[quizIndex].question : ""
                                    font.pixelSize: 15; font.weight: Font.Bold; color: dark
                                    wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                                    lineHeight: 1.3

                                    NumberAnimation on opacity {
                                        id: qAnim; from: 0; to: 1; duration: 350
                                        easing.type: Easing.OutCubic; running: false
                                    }
                                    NumberAnimation on y {
                                        id: qSlide; from: 12; to: 0; duration: 350
                                        easing.type: Easing.OutCubic; running: false
                                    }
                                }

                                // Answer options — fun pill buttons
                                Repeater {
                                    id: answerRepeater
                                    model: quizIndex < quizQuestions.length ? quizQuestions[quizIndex].answers : []

                                    delegate: Rectangle {
                                        id: ansBtn
                                        width: parent.width; height: 48; radius: 14
                                        property bool selected: {
                                            var q = quizIndex < quizQuestions.length ? quizQuestions[quizIndex] : null
                                            if (!q) return false
                                            return quizAnswers[q.trait] === modelData.value
                                        }
                                        property bool hov: false

                                        color: selected ? pink : hov ? "#FFF0F5" : surface
                                        border.color: selected ? pink : hov ? pinkLight : "#EDD6E0"
                                        border.width: selected ? 0 : 1.5

                                        Behavior on color { ColorAnimation { duration: 130 } }
                                        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutBack } }

                                        // Answer letter badge A B C D
                                        Rectangle {
                                            anchors.left: parent.left; anchors.leftMargin: 12
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 26; height: 26; radius: 8
                                            color: selected ? "#40FFFFFF" : "#F0EEF7"

                                            Text {
                                                anchors.centerIn: parent
                                                text: ["A","B","C","D"][index]
                                                font.pixelSize: 11; font.weight: Font.Bold
                                                color: selected ? "white" : sub
                                            }
                                        }

                                        Text {
                                            anchors.left: parent.left; anchors.leftMargin: 48
                                            anchors.right: parent.right; anchors.rightMargin: 12
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.text
                                            font.pixelSize: 12; font.weight: selected ? Font.DemiBold : Font.Normal
                                            color: selected ? "white" : dark
                                            wrapMode: Text.WordWrap
                                        }

                                        // Checkmark on right when selected
                                        Text {
                                            visible: selected
                                            anchors.right: parent.right; anchors.rightMargin: 14
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "✓"; font.pixelSize: 16; color: "white"; font.weight: Font.Bold
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            hoverEnabled: true
                                            onEntered: { parent.hov = true; parent.scale = 1.02 }
                                            onExited:  { parent.hov = false; parent.scale = 1.0 }
                                            onPressed: parent.scale = 0.97
                                            onReleased: parent.scale = selected ? 1.02 : 1.0
                                            onClicked: {
                                                var q = quizQuestions[quizIndex]
                                                var ans = Object.assign({}, quizAnswers)
                                                ans[q.trait] = modelData.value
                                                quizAnswers = ans
                                                registerPage.setTrait(q.trait, modelData.value)

                                                // Confetti burst + mascot wiggle
                                                quizStep.confettiBurst++
                                                mascotWiggle.start()
                                                counterPop.start()

                                                nextQuizTimer.start()
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Item { height: 8 }
                    }

                    Timer {
                        id: nextQuizTimer; interval: 480; repeat: false
                        onTriggered: {
                            if (quizIndex < quizQuestions.length - 1) {
                                quizIndex++
                                mascotBounce.start()
                                emojiAnim.running = true
                                qAnim.running = true
                                qSlide.running = true
                            } else {
                                currentStep++
                            }
                        }
                    }
                }

                // ── STEP 5: Match mode ────────────────────────────────────
                ColumnLayout {
                    spacing: 20

                    Column {
                        spacing: 6
                        Text { text: "Your Match Style 💫"; font.pixelSize: 24; font.weight: Font.Bold; color: dark }
                        Text { text: "How do you want us to find your matches?"; font.pixelSize: 14; color: sub }
                    }

                    Repeater {
                        model: [
                            { mode: "similar",  icon: "🤝", title: "Find Similar",
                              desc: "People who share your vibe, interests, and energy",
                              badge: "Most popular" },
                            { mode: "opposite", icon: "⚡", title: "Find Opposite",
                              desc: "Complementary personalities — opposites attract!",
                              badge: "Adventurous" }
                        ]
                        delegate: Rectangle {
                            Layout.fillWidth: true; height: 130; radius: 16
                            color: registerPage.matchMode === modelData.mode ? "#FFF0F3" : surface
                            border.color: registerPage.matchMode === modelData.mode ? pink : "#E5E7EB"
                            border.width: registerPage.matchMode === modelData.mode ? 2 : 1
                            Behavior on color { ColorAnimation { duration: 150 } }

                            // Selected checkmark
                            Rectangle {
                                visible: registerPage.matchMode === modelData.mode
                                anchors.top: parent.top; anchors.right: parent.right
                                anchors.margins: 14
                                width: 26; height: 26; radius: 13; color: pink
                                Text { anchors.centerIn: parent; text: "✓"; color: "#FFF"; font.pixelSize: 13 }
                            }

                            // Badge
                            Rectangle {
                                anchors.top: parent.top; anchors.left: parent.left
                                anchors.margins: 14
                                width: badgeText.width + 16; height: 22; radius: 11
                                color: "#FFF0F3"; border.color: "#FFD6E0"
                                Text {
                                    id: badgeText; anchors.centerIn: parent
                                    text: modelData.badge; font.pixelSize: 10; color: pink
                                }
                            }

                            Column {
                                anchors { fill: parent; margins: 16; topMargin: 42 }
                                spacing: 6
                                Row {
                                    spacing: 10
                                    Text { text: modelData.icon; font.pixelSize: 28 }
                                    Text { text: modelData.title; font.pixelSize: 18; font.weight: Font.Bold; color: dark; anchors.verticalCenter: parent.verticalCenter }
                                }
                                Text { text: modelData.desc; font.pixelSize: 13; color: sub; wrapMode: Text.WordWrap; width: parent.width }
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: registerPage.matchMode = modelData.mode
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            Item { height: 16 }

            // ── Error banner ─────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                height: errorMessage !== "" && currentStep !== 1 ? errBanner.height + 16 : 0
                visible: height > 0; radius: 8
                color: "#FFF1F2"; border.color: "#FECDD3"; border.width: 1
                Behavior on height { NumberAnimation { duration: 180 } }
                Text {
                    id: errBanner
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                    anchors.margins: 12
                    text: errorMessage; color: errColor; font.pixelSize: 13; wrapMode: Text.WordWrap
                }
            }

            // ── Continue / Create button ──────────────────────────────────
            Rectangle {
                Layout.fillWidth: true; height: 52; radius: 12
                opacity: isLoading ? 0.75 : 1
                Behavior on opacity { NumberAnimation { duration: 150 } }

                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: pink }
                    GradientStop { position: 1; color: pinkLight }
                }

                // Hide continue on quiz step — auto-advances on answer
                visible: currentStep !== 4

                Row {
                    anchors.centerIn: parent; spacing: 10
                    BusyIndicator { visible: isLoading; running: isLoading; width: 22; height: 22 }
                    Text {
                        text: currentStep < totalSteps ? "Continue →"
                              : (isLoading ? "Creating your profile…" : "Create My Profile ♥")
                        font.pixelSize: 15; font.weight: Font.DemiBold; color: "#FFF"
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                MouseArea {
                    anchors.fill: parent; enabled: !isLoading; cursorShape: Qt.PointingHandCursor
                    onClicked: registerPage.handleContinue()
                }
            }
        }
    }

    // ── File dialog ───────────────────────────────────────────────────────
    FileDialog {
        id: photoDialog
        title: "Choose your profile photo"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: {
            var path = selectedFile.toString()
            // Normalise path for Qt Image source
            registerPage.imagePath = path
        }
    }

    // ── Logic ─────────────────────────────────────────────────────────────
    function setTrait(key, value) {
        var v = Math.round(value)
        if      (key === "introvertness") introvertness = v
        else if (key === "adventurous")   adventurous   = v
        else if (key === "career")        career        = v
        else if (key === "tech")          tech          = v
        else if (key === "sports")        sports        = v
        else if (key === "arts")          arts          = v
        else if (key === "travel")        travel        = v
    }

    function handleContinue() {
        if (currentStep === 1) {
            if (regUsername.trim() === "") { errorMessage = "Please enter a username"; return }
            if (regPassword.length < 6)   { errorMessage = "Password must be at least 6 characters"; return }
            if (displayName.trim() === "") { errorMessage = "Please enter your display name"; return }
            if (city.trim() === "")        { errorMessage = "Please enter your city"; return }
        }
        errorMessage = ""

        if (currentStep < totalSteps) {
            currentStep++
            if (currentStep === 4) { quizIndex = 0; emojiAnim.running = true }
            return
        }

        // Final step — submit
        isLoading = true
        var rawPath = imagePath.replace("file:///", "").replace("file://", "")
        var ok = authManager.registerUser(
            regUsername.trim(), regPassword, displayName.trim(), age, gender,
            bio, rawPath, city.trim(),
            introvertness, adventurous, career, tech, sports, arts, travel, matchMode)
        if (ok) {
            authManager.login(regUsername.trim(), regPassword)
        } else {
            isLoading = false
        }
    }

    Connections {
        target: authManager
        function onRegistrationFailed(reason) {
            registerPage.isLoading = false
            registerPage.errorMessage = reason
            registerPage.currentStep = 1
        }
        function onSessionChanged() {
            if (authManager.loggedIn && registerPage.stackView) {
                registerPage.isLoading = false
                registerPage.stackView.pop()
            }
        }
    }
}
