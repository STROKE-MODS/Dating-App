import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: analyticsPage

    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false

    color: isDark ? "#120D22" : "#F4F2EF"
    Behavior on color { ColorAnimation { duration: 250 } }

    readonly property color rose:     "#FF3B6E"
    readonly property color roseDeep: "#C0275A"
    readonly property color dark:     isDark ? "#EDE8FF" : "#2D1B2E"
    readonly property color mid:      isDark ? "#C4B8D8" : "#5C3A5F"
    readonly property color sub:      isDark ? "#8A7FA0" : "#9E7BA8"
    readonly property color surface:  isDark ? "#1E1535" : "#FFFFFF"
    readonly property color border_:  isDark ? "#2E2450" : "#F0E8F0"
    readonly property color green:    "#10B981"
    readonly property color amber:    "#F59E0B"

    property var  weights: []
    property bool loaded:  false

    // ── Dynamic chart scale ───────────────────────────────────────────────
    // FIX: use (weights[i].value || 1.0) consistently — no bare .value that
    //      could return undefined and corrupt the real property with NaN.
    property real chartMax: {
        var m = 1.2
        for (var i = 0; i < weights.length; i++) {
            var v = (weights[i] && weights[i].value !== undefined) ? weights[i].value : 1.0
            if (v > m) m = v
        }
        return Math.ceil(m * 1.15 * 10) / 10
    }
    property real chartMin: {
        var mn = 1.0
        for (var i = 0; i < weights.length; i++) {
            var v = (weights[i] && weights[i].value !== undefined) ? weights[i].value : 1.0
            if (v < mn) mn = v
        }
        return Math.max(0, Math.floor((mn - 0.2) * 10) / 10)
    }

    function reload() {
        var raw = analyticsManager.getTraitWeights(authManager.currentUserId)
        var arr = []
        for (var i = 0; i < raw.length; i++) arr.push(raw[i])
        weights = arr
        loaded = true
    }

    Component.onCompleted: reload()

    Connections {
        target: matchEngine
        function onMatchesRefreshed(userId) {
            if (userId === authManager.currentUserId) analyticsPage.reload()
        }
    }

    ScrollView {
        anchors.fill: parent
        contentWidth: width
        clip: true

        Column {
            width: parent.width
            spacing: 0
            bottomPadding: 40

            // ── Header ────────────────────────────────────────────────────
            Rectangle {
                width: parent.width
                height: 72
                color: surface
                Behavior on color { ColorAnimation { duration: 250 } }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: border_ }

                RowLayout {
                    anchors { fill: parent; leftMargin: 28; rightMargin: 20 }

                    Column {
                        spacing: 4
                        Text { text: "ML Analytics"; font.pixelSize: 24; font.weight: Font.Bold; color: dark }
                        Text { text: "How the AI has learned your preferences"; font.pixelSize: 12; color: sub }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        width: 36; height: 36; radius: 18
                        color: isDark ? "#2A1F42" : "#20FF3B6E"
                        border.color: isDark ? "#FF3B6E60" : "#35FF3B6E"; border.width: 1.5
                        Text { anchors.centerIn: parent; text: "↻"; font.pixelSize: 17; color: rose }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: analyticsPage.reload()
                        }
                    }
                }
            }

            Item { width: 1; height: 24 }

            // ── Info cards ─────────────────────────────────────────────────
            Row {
                x: 24
                width: parent.width - 48
                spacing: 14

                Repeater {
                    model: [
                        { label: "Total Traits",  value: "7",       icon: "🧠", col: "#E8375A" },
                        { label: "Learning Rate", value: "5%",      icon: "📈", col: "#10B981" },
                        { label: "Weight Range",  value: "0.1–5.0", icon: "⚖",  col: "#F59E0B" }
                    ]
                    delegate: Rectangle {
                        width: (parent.width - 28) / 3
                        height: 80; radius: 16
                        color: surface
                        border.color: border_; border.width: 1
                        Behavior on color { ColorAnimation { duration: 250 } }

                        Row {
                            anchors.centerIn: parent; spacing: 12
                            Rectangle {
                                width: 40; height: 40; radius: 12
                                color: modelData.col + (isDark ? "30" : "20")
                                Text { anchors.centerIn: parent; text: modelData.icon; font.pixelSize: 18 }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 3
                                Text { text: modelData.value; font.pixelSize: 18; font.weight: Font.Bold; color: dark }
                                Text { text: modelData.label; font.pixelSize: 11; color: sub }
                            }
                        }
                    }
                }
            }

            Item { width: 1; height: 24 }

            // ── Bar chart card ─────────────────────────────────────────────
            Rectangle {
                width: parent.width - 48
                x: 24
                height: 360; radius: 20
                color: surface
                border.color: border_; border.width: 1
                Behavior on color { ColorAnimation { duration: 250 } }

                Column {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 12

                    Text { text: "Trait Weight Profile"; font.pixelSize: 16; font.weight: Font.Bold; color: dark }
                    Text { text: "Higher = more important for matching you"; font.pixelSize: 12; color: sub }

                    Item {
                        width: parent.width
                        height: parent.height - 74

                        // Gridlines
                        Repeater {
                            model: 6
                            delegate: Item {
                                width: parent.width; height: 1
                                property real tickVal: chartMin + (index / 5.0) * (chartMax - chartMin)
                                y: parent.height - ((tickVal - chartMin) / Math.max(0.001, chartMax - chartMin)) * parent.height

                                Rectangle { width: parent.width; height: 1; color: index === 0 ? (isDark ? "#4A3D72" : "#D0C0D0") : (isDark ? "#28204A" : "#F0E8F0") }
                                Text {
                                    text: tickVal.toFixed(2); font.pixelSize: 9; color: sub
                                    anchors.right: parent.left; anchors.rightMargin: 4
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }

                        // Baseline 1.0 marker
                        Item {
                            width: parent.width; height: 1
                            y: parent.height - ((1.0 - chartMin) / Math.max(0.001, chartMax - chartMin)) * parent.height
                            visible: chartMin < 1.0 && chartMax > 1.0
                            Rectangle { width: parent.width; height: 1.5; color: "#80FF3B6E" }
                            Text { text: "baseline"; font.pixelSize: 8; color: rose; anchors.right: parent.left; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter }
                        }

                        // Bars
                        Row {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left; anchors.leftMargin: 16
                            anchors.right: parent.right; anchors.rightMargin: 8
                            height: parent.height
                            spacing: 0

                            Repeater {
                                model: analyticsPage.weights
                                delegate: Item {
                                    width: parent.width / Math.max(1, analyticsPage.weights.length)
                                    height: parent.height

                                    // FIX: safe value access — no bare .value that can be undefined
                                    property real val: (modelData && modelData.value !== undefined) ? modelData.value : 1.0
                                    property real range: Math.max(0.001, chartMax - chartMin)
                                    property real barH: Math.max(4, ((val - chartMin) / range) * (parent.height - 28))
                                    property color barColor: val > (chartMax * 0.6) ? rose : val > (chartMax * 0.35) ? amber : "#B06AC4"

                                    Column {
                                        anchors.bottom: parent.bottom
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        spacing: 4

                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: val.toFixed(2); font.pixelSize: 9; font.weight: Font.Bold; color: barColor
                                        }

                                        Rectangle {
                                            id: barRect
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: Math.max(20, parent.parent.width * 0.55)
                                            height: barH; radius: 6

                                            gradient: Gradient {
                                                GradientStop { position: 0; color: barColor }
                                                GradientStop { position: 1; color: Qt.darker(barColor, 1.25) }
                                            }

                                            property real targetH: barH
                                            Component.onCompleted: { height = 0; barGrow.start() }
                                            onTargetHChanged: barGrow.restart()

                                            NumberAnimation {
                                                id: barGrow; target: barRect
                                                property: "height"; to: barRect.targetH
                                                duration: 600 + index * 80; easing.type: Easing.OutCubic
                                            }

                                            Rectangle {
                                                width: parent.width * 0.4; height: parent.height * 0.5
                                                anchors { top: parent.top; left: parent.left; margins: 3 }
                                                radius: 4; color: "#30FFFFFF"
                                            }
                                        }

                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: (modelData && modelData.label) ? modelData.label : ""
                                            font.pixelSize: 9; color: sub
                                            width: parent.parent.width - 4
                                            horizontalAlignment: Text.AlignHCenter
                                            wrapMode: Text.WordWrap
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item { width: 1; height: 20 }

            // ── Weight detail list ─────────────────────────────────────────
            Rectangle {
                width: parent.width - 48
                x: 24
                height: weightList.implicitHeight + 48; radius: 20
                color: surface; border.color: border_; border.width: 1
                Behavior on color { ColorAnimation { duration: 250 } }

                Column {
                    id: weightList
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    anchors.margins: 24
                    spacing: 0

                    Text { text: "Trait Breakdown"; font.pixelSize: 16; font.weight: Font.Bold; color: dark; bottomPadding: 4 }
                    Text { text: "Updated after every like or decline"; font.pixelSize: 12; color: sub; bottomPadding: 16 }

                    Repeater {
                        model: analyticsPage.weights
                        delegate: Rectangle {
                            width: parent.width; height: 52
                            color: index % 2 === 0 ? (isDark ? "#1A1230" : "#FDF7FF") : surface
                            radius: 8
                            Behavior on color { ColorAnimation { duration: 250 } }

                            // FIX: safe value access
                            property real val: (modelData && modelData.value !== undefined) ? modelData.value : 1.0
                            property real pct: Math.min(1.0, val / 5.0)
                            property color barCol: val > 2.5 ? rose : val > 1.5 ? amber : "#B06AC4"

                            Row {
                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                                anchors.leftMargin: 12; anchors.rightMargin: 12
                                spacing: 12

                                Text {
                                    width: 90; text: (modelData && modelData.label) ? modelData.label : ""
                                    font.pixelSize: 13; font.weight: Font.Medium; color: dark
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Rectangle {
                                    width: parent.width - 90 - 60 - 24; height: 8; radius: 4
                                    color: isDark ? "#2E2450" : "#F0E8F0"
                                    anchors.verticalCenter: parent.verticalCenter
                                    Rectangle {
                                        width: parent.width * pct
                                        height: parent.height; radius: 4; color: barCol
                                        Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                                    }
                                }

                                Rectangle {
                                    width: 52; height: 26; radius: 13
                                    color: barCol + (isDark ? "30" : "20")
                                    border.color: barCol + "60"; border.width: 1
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { anchors.centerIn: parent; text: val.toFixed(3); font.pixelSize: 11; font.weight: Font.Bold; color: barCol }
                                }
                            }
                        }
                    }
                }
            }

            Item { width: 1; height: 20 }

            // ── Explanation card ──────────────────────────────────────────
            Rectangle {
                width: parent.width - 48; x: 24
                height: explainCol.implicitHeight + 32; radius: 20
                color: isDark ? "#1C0F28" : "#FFF5F8"
                border.color: isDark ? "#4A1F38" : "#FFD0DC"; border.width: 1
                Behavior on color { ColorAnimation { duration: 250 } }

                Column {
                    id: explainCol
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    anchors.margins: 24; spacing: 10

                    Row {
                        spacing: 8
                        Text { text: "🧠"; font.pixelSize: 18 }
                        Text { text: "How AI Learns Your Preferences"; font.pixelSize: 15; font.weight: Font.Bold; color: dark; anchors.verticalCenter: parent.verticalCenter }
                    }

                    Text {
                        width: parent.width; wrapMode: Text.WordWrap; lineHeight: 1.55
                        text: "Every time you swipe right (like) or left (decline), the system " +
                              "analyses which personality traits the person had and adjusts these weights.\n\n" +
                              "• Traits where you liked similar people → weight increases\n" +
                              "• Traits where you declined → weight decreases\n" +
                              "• Weight 1.0 = neutral (default)\n" +
                              "• Weight > 1.0 = more important to you\n" +
                              "• Weight < 1.0 = less important\n\n" +
                              "The algorithm re-ranks your matches after every swipe using these updated weights."
                        font.pixelSize: 13; color: mid
                    }
                }
            }
        }
    }

    // Loading / empty state
    Column {
        anchors.centerIn: parent; spacing: 16
        visible: !analyticsPage.loaded || analyticsPage.weights.length === 0
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "📊"; font.pixelSize: 48 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "No weight data yet"; font.pixelSize: 18; font.weight: Font.Bold; color: dark }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Start swiping to let the AI learn your preferences"; font.pixelSize: 13; color: sub }
    }
}
