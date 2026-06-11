import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: quizPage
    anchors.fill: parent

    property int    userId:    -1
    property StackView stackView

    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false

    color: isDark ? "#1A1030" : "#F7F8FC"
    Behavior on color { ColorAnimation { duration: 250 } }

    readonly property color pink:      "#E8375A"
    readonly property color pinkLight: "#FF6B8A"
    readonly property color dark:      isDark ? "#F0EEFF" : "#1A1A2E"
    readonly property color sub:       isDark ? "#9590A8" : "#6B7280"
    readonly property color surface:   isDark ? "#2A1F42" : "#FFFFFF"
    readonly property color accent:    "#7C5CBF"

    // ── Quiz data ─────────────────────────────────────────────────────────
    property int currentQ: 0
    property var answers: []

    readonly property var questions: [
        {
            q: "When a disagreement comes up, you prefer to…",
            opts: ["Talk it out immediately", "Take time to cool off first",
                   "Text/message instead of talk", "Avoid the topic"]
        },
        {
            q: "How do you usually show someone you care?",
            opts: ["Say it out loud", "Do things for them",
                   "Spend quality time together", "Small gifts & surprises"]
        },
        {
            q: "When a conversation gets emotional, you tend to…",
            opts: ["Stay calm and listen", "Get emotionally involved too",
                   "Suggest practical solutions", "Need space to process alone"]
        },
        {
            q: "How do you feel about long silences in conversation?",
            opts: ["Comfortable — silence is fine", "Uneasy — I fill the gap",
                   "Depends on the person", "I prefer constant back-and-forth"]
        },
        {
            q: "Your ideal way to check in with someone close is…",
            opts: ["Daily texts or messages", "Long calls every few days",
                   "Meeting in person regularly", "When we both feel like it"]
        }
    ]

    // Style result mapping
    readonly property var styleMap: ({
        "000": "Direct Communicator",
        "001": "Thoughtful Listener",
        "010": "Expressive Partner",
        "011": "Adaptive Connector",
        "100": "Practical Supporter",
        "101": "Empathetic Processor",
        "110": "Warm Presencer",
        "111": "Harmonious Connector"
    })

    property string resultStyle: ""
    property bool   showResult: false

    // ── UI ────────────────────────────────────────────────────────────────
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Top bar
        Rectangle {
            Layout.fillWidth: true
            height: 66
            color: surface
            border.color: isDark ? "#30FFFFFF" : "#F0F0F8"; border.width: 1

            Behavior on color { ColorAnimation { duration: 250 } }

            Row {
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                spacing: 12

                Rectangle {
                    width: 36; height: 36; radius: 18
                    color: isDark ? "#2A1F42" : "#F0EEF7"
                    anchors.verticalCenter: parent.verticalCenter
                    Text { anchors.centerIn: parent; text: "←"; font.pixelSize: 18; color: dark }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: mainStackView.pop()
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text { text: "Communication Style Quiz"; font.pixelSize: 18; font.weight: Font.Bold; color: dark }
                    Text {
                        text: showResult ? "Your result is ready!" : ("Question " + (currentQ + 1) + " of " + questions.length)
                        font.pixelSize: 12; color: sub
                    }
                }
            }
        }

        // Progress bar
        Rectangle {
            Layout.fillWidth: true
            height: 4
            color: isDark ? "#2A1F42" : "#F3F4F6"
            visible: !showResult

            Rectangle {
                width: parent.width * ((currentQ) / questions.length)
                height: parent.height
                color: pink
                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            }
        }

        // Content
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // ── Question view ─────────────────────────────────────────────
            Column {
                anchors.centerIn: parent
                width: parent.width * 0.7
                spacing: 24
                visible: !showResult

                Text {
                    width: parent.width
                    text: currentQ < questions.length ? questions[currentQ].q : ""
                    font.pixelSize: 20; font.weight: Font.DemiBold
                    color: dark; wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    lineHeight: 1.4
                }

                Column {
                    width: parent.width
                    spacing: 12

                    Repeater {
                        model: currentQ < questions.length ? questions[currentQ].opts : []
                        delegate: Rectangle {
                            width: parent.width
                            height: 56
                            radius: 14
                            color: surface
                            border.color: isDark ? "#4A3D72" : "#E5E7EB"
                            border.width: 1

                            Behavior on color { ColorAnimation { duration: 120 } }
                            Behavior on border.color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                font.pixelSize: 14
                                color: dark
                                wrapMode: Text.WordWrap
                                width: parent.width - 32
                                horizontalAlignment: Text.AlignHCenter
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: {
                                    parent.color = isDark ? "#3D2A5E" : "#FFF0F3"
                                    parent.border.color = pink
                                }
                                onReleased: {
                                    parent.color = surface
                                    parent.border.color = isDark ? "#4A3D72" : "#E5E7EB"
                                }
                                onClicked: quizPage.selectAnswer(index)
                            }
                        }
                    }
                }
            }

            // ── Result view ────────────────────────────────────────────────
            Column {
                anchors.centerIn: parent
                width: parent.width * 0.6
                spacing: 28
                visible: showResult

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "🎉"
                    font.pixelSize: 52
                }

                Column {
                    width: parent.width
                    spacing: 10

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Your Communication Style"
                        font.pixelSize: 13; color: sub
                        font.letterSpacing: 1.2
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width
                        height: styleLabel.implicitHeight + 32
                        radius: 16
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: pink }
                            GradientStop { position: 1; color: pinkLight }
                        }

                        Text {
                            id: styleLabel
                            anchors.centerIn: parent
                            text: resultStyle
                            font.pixelSize: 22; font.weight: Font.Bold
                            color: "white"
                            wrapMode: Text.WordWrap
                            width: parent.width - 32
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "This has been saved to your profile and will help\nSmartMatch find your ideal connection."
                        font.pixelSize: 13; color: sub
                        wrapMode: Text.WordWrap
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        lineHeight: 1.5
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 50
                    radius: 14
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: accent }
                        GradientStop { position: 1; color: "#9B7DE8" }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Done"
                        font.pixelSize: 15; font.weight: Font.DemiBold
                        color: "white"
                    }

                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: mainStackView.pop()
                    }
                }

                // Retake link
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Retake quiz"
                    font.pixelSize: 13; color: sub
                    font.underline: true

                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: quizPage.restart()
                    }
                }
            }
        }
    }

    // ── Logic ─────────────────────────────────────────────────────────────
    function selectAnswer(optIndex) {
        answers[currentQ] = optIndex

        if (currentQ < questions.length - 1) {
            currentQ++
        } else {
            computeResult()
        }
    }

    function computeResult() {
        // Simple hashing of the first 3 answers into a 3-bit key
        var key = ""
        for (var i = 0; i < 3; i++) {
            key += (answers[i] !== undefined && answers[i] < 2) ? "0" : "1"
        }
        resultStyle = styleMap[key] || "Unique Communicator"
        showResult = true

        // Persist to profile
        if (userId > 0) {
            profileManager.setCommStyle(userId, resultStyle)
        }
    }

    function restart() {
        currentQ = 0
        answers = []
        showResult = false
        resultStyle = ""
    }
}
