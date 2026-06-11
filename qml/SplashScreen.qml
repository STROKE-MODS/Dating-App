import QtQuick 2.15
import QtQuick.Controls 2.15

// Splash / loading screen shown on app launch
// Emits: finished() when animation completes
Item {
    id: splashRoot
    anchors.fill: parent

    signal finished()

    // ─── Colors ────────────────────────────────────────────────────────────
    readonly property color pink:      "#E8375A"
    readonly property color pinkLight: "#FF6B8A"
    readonly property color pinkFaint: "#FFF0F3"
    readonly property color dark:      "#1A1A2E"
    readonly property color mid:       "#6B7280"

    // ─── Background gradient ────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#FFF0F3" }
            GradientStop { position: 0.5; color: "#FFFFFF" }
            GradientStop { position: 1.0; color: "#FFF0F3" }
        }
    }

    // ─── Floating hearts (decorative, subtle) ───────────────────────────────
    Repeater {
        model: 12
        delegate: Text {
            property real rX: Math.random()
            property real rY: Math.random() * 0.6
            property real rSize: 12 + Math.random() * 18
            property real rDur: 2800 + Math.random() * 2400
            property real rDelay: Math.random() * 1500

            x: rX * splashRoot.width
            y: splashRoot.height * rY
            text: "♥"
            font.pixelSize: rSize
            color: index % 2 === 0 ? "#FFB3C6" : "#FFCCD5"
            opacity: 0

            SequentialAnimation on opacity {
                loops: Animation.Infinite
                PauseAnimation { duration: rDelay }
                NumberAnimation { to: 0.55; duration: rDur * 0.4; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0;    duration: rDur * 0.6; easing.type: Easing.InOutSine }
            }
            SequentialAnimation on y {
                loops: Animation.Infinite
                PauseAnimation { duration: rDelay }
                NumberAnimation { to: y - 40; duration: rDur; easing.type: Easing.InOutSine }
                NumberAnimation { to: y;      duration: rDur; easing.type: Easing.InOutSine }
            }
        }
    }

    // ─── Center column ──────────────────────────────────────────────────────
    Column {
        anchors.centerIn: parent
        spacing: 0

        // Pulse ring behind the icon
        Item {
            width: 140; height: 140
            anchors.horizontalCenter: parent.horizontalCenter

            // outer glow ring
            Rectangle {
                id: pulseRing
                anchors.centerIn: parent
                width: 110; height: 110
                radius: 55
                color: "transparent"
                border.color: "#FFB3C6"
                border.width: 2
                opacity: 0

                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.7; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0;   duration: 900; easing.type: Easing.InOutSine }
                }
                SequentialAnimation on scale {
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.25; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0;  duration: 900; easing.type: Easing.InOutSine }
                }
            }

            // Logo circle
            Rectangle {
                id: logoCircle
                anchors.centerIn: parent
                width: 96; height: 96
                radius: 48
                gradient: Gradient {
                    GradientStop { position: 0; color: pink      }
                    GradientStop { position: 1; color: pinkLight }
                }

                // subtle drop shadow trick
                layer.enabled: true
                layer.effect: null   // no extra import needed, shadow via opacity layer

                Text {
                    anchors.centerIn: parent
                    text: "♥"
                    font.pixelSize: 42
                    color: "#FFFFFF"

                    SequentialAnimation on scale {
                        loops: Animation.Infinite
                        NumberAnimation { to: 1.12; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0;  duration: 700; easing.type: Easing.InOutSine }
                    }
                }
            }
        }

        // Gap
        Item { width: 1; height: 28 }

        // App name
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Smart Match"
            font.pixelSize: 34
            font.weight: Font.Bold
            color: dark
            opacity: 0

            NumberAnimation on opacity {
                id: titleFade
                to: 1; duration: 700; easing.type: Easing.OutCubic
                running: false
            }
        }

        // Tagline
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Find your person."
            font.pixelSize: 15
            color: mid
            topPadding: 6
            opacity: 0

            NumberAnimation on opacity {
                id: tagFade
                to: 1; duration: 700; easing.type: Easing.OutCubic
                running: false
            }
        }

        // Gap
        Item { width: 1; height: 48 }

        // ── Loading bar track ─────────────────────────────────────────────
        Item {
            width: 280
            height: 40
            anchors.horizontalCenter: parent.horizontalCenter

            // Track
            Rectangle {
                id: track
                anchors.centerIn: parent
                width: parent.width
                height: 6
                radius: 3
                color: "#F3D0D7"
            }

            // Fill
            Rectangle {
                id: fill
                anchors.verticalCenter: track.verticalCenter
                x: track.x
                height: track.height
                radius: track.radius
                width: 0
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: pink      }
                    GradientStop { position: 1; color: pinkLight }
                }

                // Shimmer
                Rectangle {
                    id: shimmer
                    width: 50; height: parent.height
                    radius: parent.radius
                    color: "#40FFFFFF"
                    x: -60

                    SequentialAnimation on x {
                        loops: Animation.Infinite
                        NumberAnimation { to: fill.width + 10; duration: 900; easing.type: Easing.InOutSine }
                        PauseAnimation { duration: 200 }
                        NumberAnimation { to: -60; duration: 0 }
                    }
                }
            }

            // Percentage label
            Text {
                id: pctLabel
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: track.bottom
                anchors.topMargin: 10
                text: "0%"
                font.pixelSize: 12
                color: mid
            }
        }

        // Gap
        Item { width: 1; height: 20 }

        // ── Made with Love ────────────────────────────────────────────────
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Text {
                text: "Made with"
                font.pixelSize: 13
                color: mid
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                id: heartText
                text: "♥"
                font.pixelSize: 16
                color: pink
                anchors.verticalCenter: parent.verticalCenter

                SequentialAnimation on scale {
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.3; duration: 500; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 500; easing.type: Easing.InOutSine }
                }
            }

            Text {
                text: "by Smart Match"
                font.pixelSize: 13
                color: mid
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // ─── Timeline ──────────────────────────────────────────────────────────
    SequentialAnimation {
        id: timeline
        running: false

        // 1. Fade in title + tagline together
        ScriptAction {
            script: {
                titleFade.running = true
                tagFade.running   = true
            }
        }
        PauseAnimation { duration: 400 }

        // 2. Animate the loading bar 0 → 100 %  (2.2 s)
        NumberAnimation {
            target: fill
            property: "width"
            from: 0; to: 280
            duration: 2200
            easing.type: Easing.InOutQuad
            onRunningChanged: {
                // Not needed — pctLabel updated via binding below
            }
        }

        PauseAnimation { duration: 350 }

        // 3. Fade out everything
        NumberAnimation {
            target: splashRoot
            property: "opacity"
            to: 0; duration: 500
            easing.type: Easing.InCubic
        }

        ScriptAction { script: splashRoot.finished() }
    }

    // Live % label tied to fill width
    Binding {
        target: pctLabel
        property: "text"
        value: Math.round(fill.width / 280 * 100) + "%"
    }

    Component.onCompleted: timeline.running = true
}
