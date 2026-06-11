import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: toastNotification
    width: parent ? parent.width : 400
    height: 68
    radius: 16
    color: "#FFFFFF"
    border.color: "#F0E8EE"; border.width: 1

    property string title: "Notification"
    property string message: ""

    // Drop shadow via layered rect
    Rectangle {
        anchors.fill: parent; anchors.margins: -1
        radius: parent.radius + 1; color: "transparent"
        border.color: "#20000000"; border.width: 2; z: -1
    }

    // Colored left accent bar
    Rectangle {
        width: 5; height: parent.height - 16; radius: 3
        anchors.left: parent.left; anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        gradient: Gradient {
            GradientStop { position: 0; color: "#E8375A" }
            GradientStop { position: 1; color: "#FF6B8A" }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 22; anchors.rightMargin: 14
        anchors.topMargin: 12; anchors.bottomMargin: 12
        spacing: 12

        Rectangle {
            width: 38; height: 38; radius: 19
            gradient: Gradient {
                GradientStop { position: 0; color: "#FFF0F3" }
                GradientStop { position: 1; color: "#FFE0E8" }
            }
            Text { anchors.centerIn: parent; text: "🔔"; font.pixelSize: 17 }
        }

        ColumnLayout {
            Layout.fillWidth: true; spacing: 2
            Text { text: title; font.pixelSize: 13; font.weight: Font.DemiBold; color: "#1A1A2E" }
            Text { text: message; font.pixelSize: 12; color: "#6B7280"; elide: Text.ElideRight; Layout.fillWidth: true }
        }

        Rectangle {
            width: 26; height: 26; radius: 8; color: "#F3F4F6"
            Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 12; color: "#9CA3AF" }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: toastNotification.visible = false }
        }
    }

    Timer { interval: 4500; running: true; repeat: false; onTriggered: toastNotification.visible = false }

    // Slide in from top
    y: -height
    NumberAnimation on y { from: -height; to: 0; duration: 380; easing.type: Easing.OutCubic; running: true }
    opacity: visible ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 250 } }
}
