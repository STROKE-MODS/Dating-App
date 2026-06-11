#ifndef NOTIFICATIONPOLLER_H
#define NOTIFICATIONPOLLER_H

#include <QObject>
#include <QTimer>
#include <QThread>
#include <QSet>
#include <QDateTime>
#include <QSystemTrayIcon>
#include "Databasemanager.h"

// BUG FIX: NotificationPoller previously ran poll() on the main/UI thread,
// doing 2 synchronous SQLite reads every 10 s. That directly caused the
// "Not Responding" freeze visible in the chat page.
//
// New design: the poller owns a private QThread and a private Databasemanager
// connection opened inside that thread.  All SQLite work happens off the UI
// thread.  Signals (newChatRequest, newMessage) are emitted from the worker
// thread and delivered to QML via Qt::QueuedConnection automatically because
// the receivers live on the main thread.
//
// Public API (setUserId / start / stop / isRunning) is still called from the
// main thread and is safe because it goes through invokeMethod + a mutex-
// protected copy of m_userId.

class NotificationPoller : public QObject {
    Q_OBJECT

public:
    explicit NotificationPoller(QSystemTrayIcon *tray,
                                const QString   &dbPath = QStringLiteral("smartmatch.db"),
                                QObject         *parent = nullptr);
    ~NotificationPoller();

    void setUserId(int userId);
    void start();
    void stop();
    bool isRunning() const;

signals:
    void newChatRequest(int fromUserId, const QString &fromName);
    void chatRequestAnswered(int requestId, bool accepted);
    void newMessage(int requestId, int fromUserId);

    // Internal: used to cross the thread boundary for start/stop/setUser
    void _startWorker();
    void _stopWorker();
    void _setUserIdWorker(int userId);

private slots:
    // All of these run in m_thread
    void workerInit();
    void poll();
    void onStartWorker();
    void onStopWorker();
    void onSetUserIdWorker(int userId);

private:
    void checkNewChatRequests();
    void checkNewMessages();

    // Lives on m_thread
    QThread         m_thread;
    QTimer         *m_timer  = nullptr;   // created in workerInit()
    Databasemanager *m_db    = nullptr;   // opened in workerInit()
    QString         m_dbPath;
    QSystemTrayIcon *m_tray;

    // Written from main thread (setUserId/start/stop send signals),
    // read from worker thread only after the signal is delivered.
    int      m_userId            = -1;
    int      m_lastNotifiedMsgId = 0;
    QDateTime m_lastPollTime;
};

#endif
