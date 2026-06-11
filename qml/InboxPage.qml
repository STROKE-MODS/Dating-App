import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: inboxPage
    color: isDark ? "#120D22" : "#F7F8FC"

    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false
    readonly property color dark:    isDark ? "#EDE8FF" : "#1A1A2E"
    readonly property color sub:     isDark ? "#8A80A8" : "#6B7280"
    readonly property color surface: isDark ? "#1E1535" : "#FFFFFF"
    readonly property color border_: isDark ? "#2E2450" : "#F0F0F8"
    readonly property color pink:    "#E8375A"
    readonly property color green:   "#10B981"

    property var messages: []

    // Called every time this page becomes visible
    onVisibleChanged: { if (visible) loadMessages() }

    function loadMessages() {
        // First mark all as read, then reload — no stale state
        var raw = profileManager.getAdminMessages(authManager.currentUserId)
        for (var i = 0; i < raw.length; i++) {
            if (!raw[i].is_read || raw[i].is_read === 0)
                profileManager.markAdminMessageRead(raw[i].id)
        }
        // Reload after marking
        messages = profileManager.getAdminMessages(authManager.currentUserId)
    }

    Component.onCompleted: loadMessages()

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        Rectangle {
            Layout.fillWidth: true; height: 70
            color: surface; border.color: border_; border.width: 1

            RowLayout {
                anchors { fill: parent; leftMargin: 24; rightMargin: 24 }
                Column {
                    spacing: 3
                    Text { text: "📬  Inbox"; font.pixelSize: 22; font.weight: Font.Bold; color: dark }
                    Text { text: "Messages from SmartMatch admin"; font.pixelSize: 12; color: sub }
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 34; height: 34; radius: 10
                    color: isDark ? "#2A1F42" : "#F3F4F6"
                    Text { anchors.centerIn: parent; text: "↻"; font.pixelSize: 16; color: dark }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: inboxPage.loadMessages() }
                }
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: inboxPage.messages.length === 0

            Column {
                anchors.centerIn: parent; spacing: 12
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "📭"; font.pixelSize: 48 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "No messages yet"; font.pixelSize: 16; font.weight: Font.DemiBold; color: dark }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Admin messages will appear here"; font.pixelSize: 13; color: sub }
            }
        }

        // Messages list
        ScrollView {
            Layout.fillWidth: true; Layout.fillHeight: true
            Layout.leftMargin: 20; Layout.rightMargin: 20; Layout.topMargin: 16
            clip: true
            visible: inboxPage.messages.length > 0

            ListView {
                width: parent.width
                spacing: 12
                model: inboxPage.messages

                delegate: Rectangle {
                    width: parent.width
                    height: msgCol.implicitHeight + 28
                    radius: 14
                    color: surface
                    border.color: border_; border.width: 1

                    Column {
                        id: msgCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                        spacing: 8

                        Row {
                            spacing: 8
                            Rectangle {
                                width: 28; height: 28; radius: 8
                                color: isDark ? "#2A1040" : "#FFF0F3"
                                Text { anchors.centerIn: parent; text: "🛡"; font.pixelSize: 14 }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Text { text: "SmartMatch Admin"; font.pixelSize: 13; font.weight: Font.DemiBold; color: dark }
                                Text { text: modelData.created_at ? modelData.created_at.substring(0, 16) : ""; font.pixelSize: 10; color: sub }
                            }
                        }

                        Text {
                            width: parent.width
                            text: modelData.subject || ""
                            font.pixelSize: 14; font.weight: Font.DemiBold; color: dark
                            visible: (modelData.subject || "") !== ""
                        }

                        Text {
                            width: parent.width
                            text: modelData.body || ""
                            font.pixelSize: 13; color: sub
                            wrapMode: Text.WordWrap; lineHeight: 1.5
                        }

                        // Read badge
                        Rectangle {
                            height: 22; width: rdLbl.width + 16; radius: 11
                            color: isDark ? "#0A2010" : "#F0FDF4"
                            border.color: green; border.width: 1
                            Text { id: rdLbl; anchors.centerIn: parent; text: "✓ Read"; font.pixelSize: 10; font.weight: Font.Bold; color: green }
                        }
                    }
                }
            }
        }

        Item { height: 16 }
    }
}
