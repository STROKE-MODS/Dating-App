import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

// ── Beautiful Login Screen ─────────────────────────────────────────────────
Rectangle {
    id: loginPage
    anchors.fill: parent

    // Palette
    readonly property color pink:      "#E8375A"
    readonly property color pinkLight: "#FF6B8A"
    readonly property color pinkFaint: "#FFF0F3"
    readonly property color dark:      "#1A1A2E"
    readonly property color sub:       "#6B7280"
    readonly property color err:       "#EF4444"
    readonly property color surface:   "#FFFFFF"
    readonly property color fieldBg:   "#F8F9FA"

    property string errorMessage: ""
    property bool   isLoading:    false
    property bool   passwordVisible: false

    signal signUpRequested()

    // ── Helper function so both button click and Enter key call same logic ──
    function doLogin() {
        if (usernameField.fieldText.trim() === "" || passwordField.fieldText === "") {
            loginPage.errorMessage = "Please enter your username and password"
            return
        }
        loginPage.isLoading = true
        loginPage.errorMessage = ""
        authManager.login(usernameField.fieldText.trim(), passwordField.fieldText)
    }

    // ── Two-pane background ──────────────────────────────────────────────
    Row {
        anchors.fill: parent

        // Left decorative panel
        Rectangle {
            width: loginPage.width * 0.44
            height: parent.height
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#E8375A" }
                GradientStop { position: 0.6; color: "#C42B4A" }
                GradientStop { position: 1.0; color: "#9B1E38" }
            }

            // Decorative circles
            Rectangle {
                width: 340; height: 340; radius: 170
                color: "#FFFFFF"; opacity: 0.06
                anchors { top: parent.top; left: parent.left; topMargin: -80; leftMargin: -80 }
            }
            Rectangle {
                width: 240; height: 240; radius: 120
                color: "#FFFFFF"; opacity: 0.06
                anchors { bottom: parent.bottom; right: parent.right; bottomMargin: -60; rightMargin: -60 }
            }
            Rectangle {
                width: 160; height: 160; radius: 80
                color: "#FFFFFF"; opacity: 0.05
                anchors { bottom: parent.bottom; left: parent.left; bottomMargin: 100; leftMargin: 30 }
            }

            // Floating hearts
            Repeater {
                model: 8
                delegate: Text {
                    property real rX:    0.1 + Math.random() * 0.8
                    property real rY:    0.1 + Math.random() * 0.8
                    property real rSz:   18 + Math.random() * 22
                    property real rDur:  3000 + Math.random() * 2000
                    property real rDly:  Math.random() * 2000

                    x: rX * 300
                    y: rY * loginPage.height
                    text: "♥"
                    font.pixelSize: rSz
                    color: "#FFFFFF"
                    opacity: 0

                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        PauseAnimation { duration: rDly }
                        NumberAnimation { to: 0.35; duration: rDur * 0.4; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0;    duration: rDur * 0.6; easing.type: Easing.InOutSine }
                    }
                    SequentialAnimation on y {
                        loops: Animation.Infinite
                        PauseAnimation { duration: rDly }
                        NumberAnimation { to: y - 50; duration: rDur; easing.type: Easing.InOutSine }
                        NumberAnimation { to: y;       duration: rDur; easing.type: Easing.InOutSine }
                    }
                }
            }

            // Left panel content
            Column {
                anchors.centerIn: parent
                spacing: 20
                width: parent.width * 0.7

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "♥"
                    font.pixelSize: 64
                    color: "#FFFFFF"
                    SequentialAnimation on scale {
                        loops: Animation.Infinite
                        NumberAnimation { to: 1.1; duration: 800; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutSine }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Smart Match"
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    color: "#FFFFFF"
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Where meaningful\nconnections begin."
                    font.pixelSize: 15
                    color: "#FFCCD5"
                    horizontalAlignment: Text.AlignHCenter
                    lineHeight: 1.5
                }

                // Three feature chips
                Repeater {
                    model: [
                        { icon: "🎯", label: "Smart matching algorithm" },
                        { icon: "🔒", label: "Safe & private" },
                        { icon: "💬", label: "Real conversations" }
                    ]
                    delegate: Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 10

                        Rectangle {
                            width: 30; height: 30; radius: 15
                            color: "#FFFFFF"; opacity: 0.15
                            Text {
                                anchors.centerIn: parent
                                text: modelData.icon
                                font.pixelSize: 14
                            }
                        }
                        Text {
                            text: modelData.label
                            font.pixelSize: 13
                            color: "#FFE4EA"
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }
        }

        // Right panel – form
        Rectangle {
            width: loginPage.width * 0.56
            height: parent.height
            color: "#FAFAFA"

            Flickable {
                anchors.fill: parent
                contentHeight: formCol.height + 80
                contentWidth: width
                clip: true

                Column {
                    id: formCol
                    width: Math.min(400, parent.width - 64)
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 60
                    spacing: 0

                    // Welcome text
                    Text {
                        text: "Welcome back 👋"
                        font.pixelSize: 28
                        font.weight: Font.Bold
                        color: dark
                    }
                    Item { width: 1; height: 6 }
                    Text {
                        text: "Sign in to continue your journey"
                        font.pixelSize: 14
                        color: sub
                    }

                    Item { width: 1; height: 36 }

                    // ── Username field ─────────────────────────────────
                    FieldLabel { text: "USERNAME" }
                    Item { width: 1; height: 8 }
                    InputField {
                        id: usernameField
                        width: parent.width
                        icon: "👤"
                        placeholder: "Enter your username"
                        onTextChanged: loginPage.errorMessage = ""
                        accentColor: loginPage.pink
                        // pressing Enter on username moves focus to password
                        onAccepted: passwordField.focusField()
                    }

                    Item { width: 1; height: 20 }

                    // ── Password field ─────────────────────────────────
                    FieldLabel { text: "PASSWORD" }
                    Item { width: 1; height: 8 }
                    InputField {
                        id: passwordField
                        width: parent.width
                        icon: "🔒"
                        placeholder: "Enter your password"
                        isPassword: true
                        passwordVisible: loginPage.passwordVisible
                        onTogglePassword: loginPage.passwordVisible = !loginPage.passwordVisible
                        onTextChanged: loginPage.errorMessage = ""
                        accentColor: loginPage.pink
                        // pressing Enter on password submits the form
                        onAccepted: loginPage.doLogin()
                    }

                    Item { width: 1; height: 8 }

                    // Forgot password
                    Text {
                        anchors.right: parent.right
                        text: "Forgot password?"
                        font.pixelSize: 13
                        color: loginPage.pink
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                        }
                    }

                    Item { width: 1; height: 16 }

                    // ── Error message ──────────────────────────────────
                    Rectangle {
                        width: parent.width
                        height: loginPage.errorMessage !== "" ? errRow.height + 16 : 0
                        visible: loginPage.errorMessage !== ""
                        color: "#FFF1F2"
                        radius: 8
                        border.color: "#FECDD3"
                        border.width: 1
                        clip: true

                        Behavior on height { NumberAnimation { duration: 200 } }

                        Row {
                            id: errRow
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                            anchors.margins: 12
                            spacing: 8

                            Text { text: "⚠"; font.pixelSize: 14; color: loginPage.err }
                            Text {
                                text: loginPage.errorMessage
                                font.pixelSize: 13
                                color: loginPage.err
                                wrapMode: Text.WordWrap
                                width: parent.width - 30
                            }
                        }
                    }

                    Item { width: 1; height: loginPage.errorMessage !== "" ? 16 : 0 }

                    // ── Sign in button ─────────────────────────────────
                    Rectangle {
                        id: signInBtn
                        width: parent.width
                        height: 52
                        radius: 10
                        opacity: loginPage.isLoading ? 0.75 : 1
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: loginPage.pink      }
                            GradientStop { position: 1; color: loginPage.pinkLight }
                        }

                        Behavior on opacity { NumberAnimation { duration: 150 } }

                        // Shine overlay
                        Rectangle {
                            width: parent.width * 0.5; height: parent.height * 0.5
                            anchors { top: parent.top; left: parent.left; margins: 2 }
                            radius: parent.radius
                            color: "#15FFFFFF"
                        }

                        Row {
                            anchors.centerIn: parent
                            spacing: 10

                            BusyIndicator {
                                visible: loginPage.isLoading
                                running: loginPage.isLoading
                                width: 22; height: 22
                            }
                            Text {
                                text: loginPage.isLoading ? "Signing in…" : "Sign In"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                color: "#FFFFFF"
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !loginPage.isLoading
                            cursorShape: Qt.PointingHandCursor
                            onPressed:  signInBtn.opacity = 0.85
                            onReleased: signInBtn.opacity = 1
                            onClicked:  loginPage.doLogin()
                        }
                    }

                    Item { width: 1; height: 28 }

                    // Divider
                    Row {
                        width: parent.width
                        spacing: 12
                        Rectangle { width: (parent.width - orText.width - 24) / 2; height: 1; color: "#E5E7EB"; anchors.verticalCenter: parent.verticalCenter }
                        Text { id: orText; text: "or"; font.pixelSize: 13; color: sub }
                        Rectangle { width: (parent.width - orText.width - 24) / 2; height: 1; color: "#E5E7EB"; anchors.verticalCenter: parent.verticalCenter }
                    }

                    Item { width: 1; height: 28 }

                    // Sign up
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 4
                        Text { text: "New to Smart Match?"; font.pixelSize: 14; color: sub; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            text: "Create account"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: loginPage.pink
                            anchors.verticalCenter: parent.verticalCenter
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: loginPage.signUpRequested()
                            }
                        }
                    }

                    Item { width: 1; height: 40 }

                    // Made with love footer
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 4
                        Text { text: "Made with"; font.pixelSize: 12; color: "#C4C9D4" }
                        Text {
                            text: "♥"
                            font.pixelSize: 13
                            color: loginPage.pink
                            SequentialAnimation on scale {
                                loops: Animation.Infinite
                                NumberAnimation { to: 1.25; duration: 600; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1.0;  duration: 600; easing.type: Easing.InOutSine }
                            }
                        }
                        Text { text: "by Smart Match"; font.pixelSize: 12; color: "#C4C9D4" }
                    }
                }
            }
        }
    }

    // ── Auth connections ─────────────────────────────────────────────────
    Connections {
        target: authManager
        function onLoginFailed(reason) {
            loginPage.isLoading = false
            loginPage.errorMessage = reason
        }
        function onSessionChanged() {
            loginPage.isLoading = false
            loginPage.errorMessage = ""
        }
    }

    // ── Helper components ─────────────────────────────────────────────────
    component FieldLabel: Text {
        font.pixelSize: 11
        font.weight: Font.Medium
        color: loginPage.sub
        font.letterSpacing: 0.8
    }

    component InputField: Rectangle {
        id: fieldRoot
        height: 50
        radius: 10
        color: loginPage.fieldBg
        border.color: _tf.activeFocus ? accentColor : "#E5E7EB"
        border.width: _tf.activeFocus ? 2 : 1

        property string icon: ""
        property string placeholder: ""
        property bool   isPassword: false
        property bool   passwordVisible: false
        property color  accentColor: "#E8375A"
        property alias  fieldText: _tf.text

        signal togglePassword()
        signal textChanged()
        signal accepted()          // ← NEW: fired when user presses Enter

        function focusField() { _tf.forceActiveFocus() }   // ← NEW: lets username field move focus to password

        Behavior on border.color { ColorAnimation { duration: 150 } }

        Row {
            anchors { fill: parent; margins: 12 }
            spacing: 10

            Text {
                text: fieldRoot.icon
                font.pixelSize: 16
                anchors.verticalCenter: parent.verticalCenter
            }

            TextField {
                id: _tf
                width: fieldRoot.isPassword
                       ? parent.width - 40 - parent.spacing * 2 - 16
                       : parent.width - 26 - parent.spacing - 16
                anchors.verticalCenter: parent.verticalCenter
                placeholderText: fieldRoot.placeholder
                placeholderTextColor: "#9CA3AF"
                background: Item {}
                color: loginPage.dark
                font.pixelSize: 14
                echoMode: (fieldRoot.isPassword && !fieldRoot.passwordVisible)
                          ? TextInput.Password : TextInput.Normal
                onTextChanged: fieldRoot.textChanged()
                onAccepted:    fieldRoot.accepted()    // ← NEW: wire Enter key up
            }

            // Eye toggle (only for password)
            ToolButton {
                visible: fieldRoot.isPassword
                text: fieldRoot.passwordVisible ? "🙈" : "👁"
                width: 28; height: 28
                background: Item {}
                anchors.verticalCenter: parent.verticalCenter
                onClicked: fieldRoot.togglePassword()
            }
        }
    }
}
