import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: followListPage

    property var    stackView:  null
    property int    userId:     -1
    property string listType:   "following"   // "following" or "followers"

    readonly property bool isDark: typeof mainShell !== "undefined" ? mainShell.darkMode : false
    color: isDark ? "#120D22" : "#F7F8FC"

    readonly property color dark:    isDark ? "#EDE8FF" : "#1A1A2E"
    readonly property color sub:     isDark ? "#8A80A8" : "#6B7280"
    readonly property color surface: isDark ? "#1E1535" : "#FFFFFF"
    readonly property color border_: isDark ? "#2E2450" : "#F0F0F8"
    readonly property color pink:    "#E8375A"

    property var items: []

    function loadList() {
        if (listType === "following")
            items = profileManager.getFollowingList(userId)
        else
            items = profileManager.getFollowersList(userId)
    }

    Component.onCompleted: loadList()

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header
        Rectangle {
            Layout.fillWidth: true; height: 60
            color: surface; border.color: border_; border.width: 1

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
                            if (followListPage.stackView) followListPage.stackView.pop()
                            else if (typeof mainStackView !== "undefined") mainStackView.pop()
                        }
                    }
                }

                Text {
                    text: listType === "following" ? "Following" : "Followers"
                    font.pixelSize: 18; font.weight: Font.DemiBold; color: dark
                    Layout.fillWidth: true
                }

                Rectangle {
                    height: 28; width: countBadge.width + 20; radius: 14
                    color: pink + "20"; border.color: pink + "60"; border.width: 1
                    Text {
                        id: countBadge
                        anchors.centerIn: parent
                        text: followListPage.items.length
                        font.pixelSize: 13; font.weight: Font.Bold; color: pink
                    }
                }
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true; Layout.fillHeight: true
            visible: followListPage.items.length === 0

            Column {
                anchors.centerIn: parent; spacing: 12
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: listType === "following" ? "💔" : "🫂"
                    font.pixelSize: 48
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: listType === "following" ? "Not following anyone yet" : "No followers yet"
                    font.pixelSize: 15; font.weight: Font.DemiBold; color: dark
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: listType === "following" ? "Like profiles to follow them" : "Others will appear here when they like you"
                    font.pixelSize: 13; color: sub
                }
            }
        }

        // List
        ScrollView {
            Layout.fillWidth: true; Layout.fillHeight: true
            Layout.margins: 16; clip: true
            visible: followListPage.items.length > 0

            ListView {
                width: parent.width; spacing: 10
                model: followListPage.items

                delegate: Rectangle {
                    width: parent.width; height: 68; radius: 14
                    color: surface; border.color: border_; border.width: 1

                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                        spacing: 12

                        // Avatar
                        Rectangle {
                            width: 44; height: 44; radius: 22; clip: true
                            color: pink + "30"

                            Image {
                                anchors.fill: parent
                                source: {
                                    var p = modelData.image_path || ""
                                    if (!p) return ""
                                    return p.startsWith("file:") ? p : "file:///" + p
                                }
                                fillMode: Image.PreserveAspectCrop
                                visible: source !== "" && status === Image.Ready
                            }

                            Text {
                                anchors.centerIn: parent
                                text: (modelData.display_name || "?").charAt(0).toUpperCase()
                                font.pixelSize: 18; font.weight: Font.Bold; color: pink
                                visible: parent.children[0].source === "" || parent.children[0].status !== Image.Ready
                            }
                        }

                        Column {
                            spacing: 3; Layout.fillWidth: true
                            Text {
                                text: modelData.display_name || "Unknown"
                                font.pixelSize: 14; font.weight: Font.DemiBold; color: dark
                            }
                            Text {
                                text: (modelData.age ? modelData.age + " yrs" : "") +
                                      (modelData.age && modelData.city ? "  ·  " : "") +
                                      (modelData.city || "")
                                font.pixelSize: 12; color: sub
                                visible: (modelData.age || 0) > 0 || (modelData.city || "") !== ""
                            }
                        }

                        // Since date
                        Text {
                            text: modelData.created_at ? modelData.created_at.substring(0,10) : ""
                            font.pixelSize: 10; color: sub
                        }
                    }
                }
            }
        }

        Item { height: 16 }
    }
}