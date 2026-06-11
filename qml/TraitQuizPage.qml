import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: traitQuizPage
    property var    stackView: null
    property int    userId:    -1

    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false
    color: isDark ? "#120D22" : "#F7F0FF"
    Behavior on color { ColorAnimation { duration: 250 } }

    readonly property color pink:    "#E8375A"
    readonly property color purple:  "#7C3AED"
    readonly property color dark:    isDark ? "#EDE8FF" : "#1A1A2E"
    readonly property color sub:     isDark ? "#8A80A8" : "#6B7280"
    readonly property color surface: isDark ? "#1E1535" : "#FFFFFF"
    readonly property color green:   "#10B981"

    // ── State ─────────────────────────────────────────────────────────────────
    property var    questions:      []
    property int    currentQ:       0
    property var    answers:        ({})   // trait -> accumulated score
    property bool   loading:        true
    property bool   completed:      false
    property string loadError:      ""
    property int    selectedOption: -1

    // Groq API key — replace with your key
    readonly property string groqApiKey: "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"

    // ── Load questions from Groq ──────────────────────────────────────────────
    function loadQuestions() {
        loading   = true
        loadError = ""
        questions = []
        currentQ  = 0
        answers   = {}
        completed = false
        selectedOption = -1

        var seed = Math.floor(Math.random() * 99999)
        var prompt = "Generate exactly 10 personality quiz questions to discover someone's traits. " +
            "Each question must map to one of these 7 traits: introvertness, adventurous, career, tech, sports, arts, travel. " +
            "Make them fun, quirky, and goofy — not boring corporate questions. Use emojis. " +
            "Each question has exactly 4 answer options scored 0-100 for that trait. " +
            "Random seed: " + seed + " — make questions completely different each time. " +
            "Respond ONLY with a JSON array, no markdown, no explanation. Format: " +
            '[{"question":"...","emoji":"🎯","trait":"introvertness","options":[{"text":"...","score":80},{"text":"...","score":60},{"text":"...","score":30},{"text":"...","score":10}]}]'

        var xhr = new XMLHttpRequest()
        xhr.open("POST", "https://api.groq.com/openai/v1/chat/completions")
        xhr.setRequestHeader("Content-Type", "application/json")
        xhr.setRequestHeader("Authorization", "Bearer " + groqApiKey)

        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            if (xhr.status === 200) {
                try {
                    var resp = JSON.parse(xhr.responseText)
                    var content = resp.choices[0].message.content
                    // Strip markdown fences if present
                    content = content.replace(/```json|```/g, "").trim()
                    var parsed = JSON.parse(content)
                    questions = parsed
                    loading = false
                } catch(e) {
                    loadError = "Failed to parse questions. Tap retry."
                    loading = false
                }
            } else {
                loadError = "Network error (" + xhr.status + "). Check your API key."
                loading = false
            }
        }

        xhr.send(JSON.stringify({
            model: "llama3-8b-8192",
            max_tokens: 2000,
            messages: [{ role: "user", content: prompt }]
        }))
    }

    function selectOption(optionIndex) {
        if (selectedOption !== -1) return
        selectedOption = optionIndex
        var q = questions[currentQ]
        var trait = q.trait
        var score = q.options[optionIndex].score
        var cur = answers[trait] !== undefined ? answers[trait] : []
        var updated = {}
        for (var k in answers) updated[k] = answers[k]
        if (!updated[trait]) updated[trait] = []
        updated[trait] = updated[trait].concat([score])
        answers = updated

        // Auto advance after short delay
        advanceTimer.restart()
    }

    function nextQuestion() {
        selectedOption = -1
        if (currentQ + 1 >= questions.length) {
            saveAndFinish()
        } else {
            currentQ++
        }
    }

    function saveAndFinish() {
        // Average scores per trait, clamp 0-100
        var traits = ["introvertness","adventurous","career","tech","sports","arts","travel"]
        var result = {}
        for (var i = 0; i < traits.length; i++) {
            var t = traits[i]
            var scores = answers[t] || []
            if (scores.length === 0) {
                result[t] = 50
            } else {
                var sum = 0
                for (var j = 0; j < scores.length; j++) sum += scores[j]
                result[t] = Math.round(sum / scores.length)
            }
        }
        profileManager.saveTraits(userId, result)
        completed = true
    }

    Timer {
        id: advanceTimer
        interval: 800; repeat: false
        onTriggered: traitQuizPage.nextQuestion()
    }

    Component.onCompleted: loadQuestions()

    // ── UI ────────────────────────────────────────────────────────────────────
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        Rectangle {
            Layout.fillWidth: true; height: 64
            color: surface; border.color: isDark ? "#2E2450" : "#F0F0F8"; border.width: 1

            RowLayout {
                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                spacing: 12

                Rectangle {
                    width: 36; height: 36; radius: 10
                    color: isDark ? "#2A1F42" : "#F3F4F6"
                    Text { anchors.centerIn: parent; text: "←"; font.pixelSize: 18; color: dark }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (traitQuizPage.stackView) traitQuizPage.stackView.pop()
                            else if (typeof mainStackView !== "undefined") mainStackView.pop()
                        }
                    }
                }

                Column {
                    spacing: 2
                    Text { text: "✨ Personality Quiz"; font.pixelSize: 17; font.weight: Font.Bold; color: dark }
                    Text {
                        text: loading ? "Loading questions..." :
                              completed ? "All done!" :
                              "Q " + (currentQ + 1) + " of " + questions.length
                        font.pixelSize: 11; color: sub
                    }
                }

                Item { Layout.fillWidth: true }

                // Refresh button
                Rectangle {
                    width: 36; height: 36; radius: 10
                    color: isDark ? "#2A1F42" : "#F3F4F6"
                    visible: !loading && !completed
                    Text { anchors.centerIn: parent; text: "↻"; font.pixelSize: 16; color: purple }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: traitQuizPage.loadQuestions() }
                }
            }
        }

        // Progress bar
        Rectangle {
            Layout.fillWidth: true; height: 4
            color: isDark ? "#2E2450" : "#F0F0F8"
            visible: !loading && !completed && questions.length > 0
            Rectangle {
                height: parent.height; radius: 2
                color: purple
                width: parent.width * ((currentQ) / Math.max(1, questions.length))
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
        }

        // ── Loading state ─────────────────────────────────────────────────────
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: loading && loadError === ""

            Column {
                anchors.centerIn: parent; spacing: 20

                // Animated circles
                Item {
                    width: 80; height: 80
                    anchors.horizontalCenter: parent.horizontalCenter

                    Repeater {
                        model: 3
                        delegate: Rectangle {
                            width: 16; height: 16; radius: 8
                            color: [pink, purple, "#F59E0B"][index]
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.width / 2 - 8 + (index - 1) * 26

                            SequentialAnimation on y {
                                loops: Animation.Infinite
                                NumberAnimation { to: -18; duration: 400; easing.type: Easing.OutCubic }
                                NumberAnimation { to: 0;   duration: 400; easing.type: Easing.InCubic }
                                PauseAnimation  { duration: index * 120 }
                            }
                        }
                    }
                }

                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Cooking up your questions..."; font.pixelSize: 16; font.weight: Font.DemiBold; color: dark }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Groq AI is crafting something fun 🎲"; font.pixelSize: 13; color: sub }
            }
        }

        // ── Error state ───────────────────────────────────────────────────────
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: loadError !== ""

            Column {
                anchors.centerIn: parent; spacing: 16
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "😕"; font.pixelSize: 48 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: loadError; font.pixelSize: 14; color: dark; wrapMode: Text.WordWrap; width: 260; horizontalAlignment: Text.AlignHCenter }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 140; height: 44; radius: 22
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: pink } GradientStop { position: 1; color: purple } }
                    Text { anchors.centerIn: parent; text: "↻  Retry"; font.pixelSize: 14; font.weight: Font.Bold; color: "#FFF" }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: traitQuizPage.loadQuestions() }
                }
            }
        }

        // ── Completed state ───────────────────────────────────────────────────
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: completed

            Column {
                anchors.centerIn: parent; spacing: 20; width: parent.width - 60

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "🎉"
                    font.pixelSize: 64

                    SequentialAnimation on scale {
                        running: completed; loops: 3
                        NumberAnimation { to: 1.3; duration: 200 }
                        NumberAnimation { to: 1.0; duration: 200 }
                    }
                }

                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Traits Updated!"; font.pixelSize: 24; font.weight: Font.Bold; color: dark }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Your personality profile has been refreshed based on your answers."; font.pixelSize: 13; color: sub; wrapMode: Text.WordWrap; width: parent.width; horizontalAlignment: Text.AlignHCenter }

                // Show trait results
                Rectangle {
                    width: parent.width; radius: 16
                    height: resultsCol.implicitHeight + 24
                    color: surface; border.color: isDark ? "#2E2450" : "#F0F0F8"; border.width: 1

                    Column {
                        id: resultsCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                        spacing: 10

                        Text { text: "Your new trait scores"; font.pixelSize: 13; font.weight: Font.DemiBold; color: sub }

                        Repeater {
                            model: ["introvertness","adventurous","career","tech","sports","arts","travel"]
                            delegate: Row {
                                width: parent.width; spacing: 10
                                property var traits: profileManager.getTraits(traitQuizPage.userId)
                                property int val: traits[modelData] || 50

                                Text { text: ["🧠","🏕️","💼","💻","⚽","🎨","✈️"][index]; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: modelData.charAt(0).toUpperCase() + modelData.slice(1); font.pixelSize: 12; color: dark; width: 100; anchors.verticalCenter: parent.verticalCenter }
                                Rectangle {
                                    width: parent.width - 160; height: 8; radius: 4
                                    color: isDark ? "#2E2450" : "#F0F0F8"
                                    anchors.verticalCenter: parent.verticalCenter
                                    Rectangle {
                                        width: parent.width * (val / 100)
                                        height: parent.height; radius: 4
                                        color: purple
                                        Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                                    }
                                }
                                Text { text: val + "%"; font.pixelSize: 11; font.weight: Font.Bold; color: purple; anchors.verticalCenter: parent.verticalCenter }
                            }
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 12

                    Rectangle {
                        width: 140; height: 46; radius: 23
                        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: pink } GradientStop { position: 1; color: purple } }
                        Text { anchors.centerIn: parent; text: "🔄  Retake"; font.pixelSize: 14; font.weight: Font.Bold; color: "#FFF" }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: traitQuizPage.loadQuestions() }
                    }

                    Rectangle {
                        width: 140; height: 46; radius: 23
                        color: isDark ? "#2A1F42" : "#F3F4F6"
                        border.color: isDark ? "#4A3D72" : "#E5E7EB"; border.width: 1
                        Text { anchors.centerIn: parent; text: "✓  Done"; font.pixelSize: 14; font.weight: Font.DemiBold; color: dark }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (traitQuizPage.stackView) traitQuizPage.stackView.pop()
                                else if (typeof mainStackView !== "undefined") mainStackView.pop()
                            }
                        }
                    }
                }
            }
        }

        // ── Question state ────────────────────────────────────────────────────
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: !loading && !completed && loadError === "" && questions.length > 0

            property var q: questions.length > 0 ? questions[currentQ] : null

            ScrollView {
                anchors.fill: parent
                anchors.margins: 20
                clip: true

                Column {
                    width: parent.width
                    spacing: 20

                    // Question card
                    Rectangle {
                        width: parent.width; radius: 20
                        height: qCol.implicitHeight + 32
                        color: surface
                        border.color: isDark ? "#2E2450" : "#F0F0F8"; border.width: 1

                        // Animated entrance
                        opacity: 0
                        x: 40
                        Component.onCompleted: { entranceAnim.start() }
                        onVisibleChanged: if (visible) { opacity = 0; x = 40; entranceAnim.start() }

                        ParallelAnimation {
                            id: entranceAnim
                            NumberAnimation { target: parent; property: "opacity"; to: 1; duration: 350; easing.type: Easing.OutCubic }
                            NumberAnimation { target: parent; property: "x"; to: 0; duration: 350; easing.type: Easing.OutCubic }
                        }

                        Column {
                            id: qCol
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
                            spacing: 12

                            // Trait badge
                            Rectangle {
                                height: 24; width: traitLbl.width + 20; radius: 12
                                color: purple + "20"; border.color: purple + "60"; border.width: 1
                                Text {
                                    id: traitLbl
                                    anchors.centerIn: parent
                                    text: parent.parent.parent.parent.parent.q ? parent.parent.parent.parent.parent.q.trait : ""
                                    font.pixelSize: 10; font.weight: Font.Bold; color: purple
                                }
                            }

                            // Emoji
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: parent.parent.parent.parent.q ? parent.parent.parent.parent.q.emoji : "🎯"
                                font.pixelSize: 48

                                SequentialAnimation on scale {
                                    running: true; loops: 1
                                    NumberAnimation { to: 1.2; duration: 200 }
                                    NumberAnimation { to: 1.0; duration: 200 }
                                }
                            }

                            Text {
                                width: parent.width
                                text: parent.parent.parent.parent.q ? parent.parent.parent.parent.q.question : ""
                                font.pixelSize: 16; font.weight: Font.DemiBold; color: dark
                                wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                        }
                    }

                    // Options
                    Repeater {
                        model: parent.parent.parent.q ? parent.parent.parent.q.options : []
                        delegate: Rectangle {
                            width: parent.width; height: optTxt.implicitHeight + 28; radius: 16
                            property bool isSelected: traitQuizPage.selectedOption === index
                            property bool isWrong:    traitQuizPage.selectedOption !== -1 && !isSelected

                            color: isSelected ? purple : (isWrong ? (isDark ? "#1A1535" : "#F9FAFB") : surface)
                            border.color: isSelected ? purple : (isDark ? "#2E2450" : "#E5E7EB")
                            border.width: isSelected ? 2 : 1
                            opacity: isWrong ? 0.5 : 1.0

                            Behavior on color   { ColorAnimation  { duration: 200 } }
                            Behavior on opacity { NumberAnimation  { duration: 200 } }
                            Behavior on scale   { NumberAnimation  { duration: 100 } }

                            // Bounce on select
                            SequentialAnimation on scale {
                                running: isSelected
                                NumberAnimation { to: 0.96; duration: 80 }
                                NumberAnimation { to: 1.0;  duration: 120; easing.type: Easing.OutBack }
                            }

                            Row {
                                anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                                spacing: 12

                                // Option letter badge
                                Rectangle {
                                    width: 28; height: 28; radius: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: isSelected ? "#FFFFFF30" : (isDark ? "#2A1F42" : "#F3F4F6")
                                    Text {
                                        anchors.centerIn: parent
                                        text: ["A","B","C","D"][index]
                                        font.pixelSize: 12; font.weight: Font.Bold
                                        color: isSelected ? "#FFF" : purple
                                    }
                                }

                                Text {
                                    id: optTxt
                                    width: parent.width - 60
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.text
                                    font.pixelSize: 14
                                    color: isSelected ? "#FFF" : dark
                                    wrapMode: Text.WordWrap; lineHeight: 1.4
                                }

                                // Checkmark on select
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "✓"; font.pixelSize: 16; color: "#FFF"
                                    visible: isSelected
                                }
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                enabled: traitQuizPage.selectedOption === -1
                                onClicked: traitQuizPage.selectOption(index)
                            }
                        }
                    }

                    Item { height: 20 }
                }
            }
        }

        Item { height: 8 }
    }
}
