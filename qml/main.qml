import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import QtQuick.Controls.Material 2.15
import QtMultimedia

ApplicationWindow {
    id: appWindow
    width: 1100; height: 720
    minimumWidth: 1100; minimumHeight: 720
    visible: true
    title: "Smart Match"
    color: "#FAFAFA"

    SplashScreen {
        id: splash
        z: 100
        anchors.fill: parent
        visible: true
        onFinished: {
            splash.visible = false
            if (authManager.loggedIn)
                stackView.replace(mainShellHost)
        }
    }

    StackView {
        id: stackView
        objectName: "stackView"
        anchors.fill: parent
        initialItem: loginHost
        opacity: splash.visible ? 0 : 1
        Behavior on opacity {
            NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
        }
    }

    Component {
        id: loginHost
        Item {
            anchors.fill: parent
            LoginPage {
                id: loginPageItem
                anchors.fill: parent
            }
            Connections {
                target: loginPageItem
                function onSignUpRequested() {
                    stackView.push("qrc:/qml/RegisterPage.qml",
                                   { "stackView": stackView })
                }
            }
        }
    }

    Component {
        id: mainShellHost
        MainShell {
            anchors.fill: parent
        }
    }

    Connections {
        target: authManager
        function onSessionChanged() {
            if (authManager.loggedIn) {
                while (stackView.depth > 1)
                    stackView.pop()
                stackView.replace(mainShellHost)
            } else {
                stackView.replace(loginHost)
            }
        }
    }

    // ── Sound system ──────────────────────────────────────────────────────
    SoundManager {
        id: soundManager
    }
    // REPLACE WITH:
    function playLike()    { soundManager.playLike()    }
    function playNope()    { soundManager.playNope()    }
    function playClick()   { soundManager.playClick()   }
    function playMatch()   { soundManager.playMatch()   }
    function playWhoosh()  { soundManager.playWhoosh()  }
    function playSend()    { soundManager.playSend()    }
    function playSuccess() { soundManager.playSuccess() }
    function playPop()     { soundManager.playPop()     }

    function showToast(title, message) {
        toastLoader.setSource("qrc:/qml/ToastNotification.qml", {
            "title": title,
            "message": message
        })
    }

    Loader {
        id: toastLoader
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16
        z: 999
        height: toastLoader.item ? toastLoader.item.height : 0
    }

    Connections {
        target: notifPoller
        function onNewChatRequest(fromUserId, fromName) {
            appWindow.showToast("New chat request", fromName + " wants to chat")
        }
        function onNewMessage(requestId, fromUserId) {
            appWindow.showToast("New message", "You have a new message")
        }
    }
}
