#include "NotificationPoller.h"
#include <QDebug>
#include <QMetaObject>

// ---------------------------------------------------------------------------
// Construction / destruction
// ---------------------------------------------------------------------------

NotificationPoller::NotificationPoller(QSystemTrayIcon *tray,
                                       const QString   &dbPath,
                                       QObject         *parent)
    : QObject(parent), m_dbPath(dbPath), m_tray(tray)
{
    // Move *this* to the worker thread so that all slots execute there.
    // moveToThread(&m_thread);

    // workerInit() opens the DB connection and creates the timer inside the
    // worker thread — that is the only safe place to do it.
    connect(&m_thread, &QThread::started, this, &NotificationPoller::workerInit);

    // Internal cross-thread signals (main → worker)
    connect(this, &NotificationPoller::_startWorker,
            this, &NotificationPoller::onStartWorker,   Qt::QueuedConnection);
    connect(this, &NotificationPoller::_stopWorker,
            this, &NotificationPoller::onStopWorker,    Qt::QueuedConnection);
    connect(this, &NotificationPoller::_setUserIdWorker,
            this, &NotificationPoller::onSetUserIdWorker, Qt::QueuedConnection);

    m_thread.start();
}

NotificationPoller::~NotificationPoller()
{
    // Ask the event loop to quit, then wait for the thread to finish cleanly.
    m_thread.quit();
    m_thread.wait();
}

// ---------------------------------------------------------------------------
// Public API — called from the main thread
// ---------------------------------------------------------------------------

void NotificationPoller::setUserId(int userId)
{
    // Cross the thread boundary via a queued signal.
    emit _setUserIdWorker(userId);
}

void NotificationPoller::start()
{
    emit _startWorker();
}

void NotificationPoller::stop()
{
    emit _stopWorker();
}

bool NotificationPoller::isRunning() const
{
    // m_timer is created on the worker thread; checking isActive() from the
    // main thread is a data race.  Return a conservative approximation using
    // the thread state instead.
    return m_thread.isRunning() && (m_userId > 0);
}

// ---------------------------------------------------------------------------
// Worker-thread slots
// ---------------------------------------------------------------------------

void NotificationPoller::workerInit()
{
    // Opens a dedicated SQLite connection for this thread.
    m_db = new Databasemanager();
    QString connName = QStringLiteral("notif_poller_%1")
                           .arg(reinterpret_cast<quintptr>(QThread::currentThreadId()));
    if (!m_db->openDatabase(m_dbPath, connName)) {
        qWarning() << "NotificationPoller: failed to open DB connection";
        delete m_db;
        m_db = nullptr;
        return;
    }

    m_timer = new QTimer(this);
    m_timer->setInterval(10000);   // 10 s
    connect(m_timer, &QTimer::timeout, this, &NotificationPoller::poll);
    qDebug() << "NotificationPoller worker initialised on thread"
             << QThread::currentThreadId();
}

void NotificationPoller::onStartWorker()
{
    if (!m_db || !m_timer) return;
    if (m_userId <= 0) {
        qDebug() << "NotificationPoller: cannot start without valid userId";
        return;
    }
    m_lastPollTime = QDateTime::currentDateTime();
    m_timer->start();
    qDebug() << "NotificationPoller started for user" << m_userId;
}

void NotificationPoller::onStopWorker()
{
    if (m_timer) m_timer->stop();
    qDebug() << "NotificationPoller stopped";
}

void NotificationPoller::onSetUserIdWorker(int userId)
{
    m_userId            = userId;
    m_lastNotifiedMsgId = 0;
    m_lastPollTime      = QDateTime::currentDateTime().addSecs(-86400);
}

// ---------------------------------------------------------------------------
// Poll — runs entirely on the worker thread
// ---------------------------------------------------------------------------

void NotificationPoller::poll()
{
    if (m_userId <= 0 || !m_db) return;
    checkNewChatRequests();
    checkNewMessages();
    m_lastPollTime = QDateTime::currentDateTime();
}

void NotificationPoller::checkNewChatRequests()
{
    QList<QVariantMap> newRequests = m_db->selectQuery(
        "SELECT cr.id, cr.from_user_id, COALESCE(p.display_name, 'Someone') as display_name "
        "FROM chat_requests cr "
        "LEFT JOIN profiles p ON p.user_id = cr.from_user_id "
        "WHERE cr.to_user_id = ? "
        "AND cr.status = 'pending' "
        "AND (cr.notified = 0 OR cr.notified IS NULL)",
        {m_userId});

    if (newRequests.isEmpty()) return;

    for (const auto &req : std::as_const(newRequests)) {
        QString fromName   = req.value("display_name", "Someone").toString();
        if (fromName.isEmpty()) fromName = "Someone";
        int reqId      = req.value("id").toInt();
        int fromUserId = req.value("from_user_id").toInt();

        m_db->execQuery("UPDATE chat_requests SET notified = 1 WHERE id = ?", {reqId});

        if (m_tray && m_tray->isVisible()) {
            // showMessage is thread-safe in Qt (queued internally)
            m_tray->showMessage("New Chat Request",
                                fromName + " wants to chat with you",
                                QSystemTrayIcon::NoIcon, 4000);
        }
        // Qt delivers this to QML via QueuedConnection automatically
        // because the receiver (QML Connections) lives on the main thread.
        emit newChatRequest(fromUserId, fromName);
    }
}

void NotificationPoller::checkNewMessages()
{
    QList<QVariantMap> newMessages = m_db->selectQuery(
        "SELECT m.id, m.request_id, m.sender_id "
        "FROM messages m "
        "JOIN chat_requests cr ON cr.id = m.request_id "
        "WHERE m.sender_id != ? "
        "AND m.read_at IS NULL "
        "AND cr.status = 'accepted' "
        "AND (cr.from_user_id = ? OR cr.to_user_id = ?) "
        "AND m.id > ? "
        "ORDER BY m.id ASC",
        {m_userId, m_userId, m_userId, m_lastNotifiedMsgId});

    if (newMessages.isEmpty()) return;

    bool showedTray = false;
    QSet<int> notifiedRequests;

    for (const auto &msg : std::as_const(newMessages)) {
        int msgId = msg.value("id").toInt();
        int reqId = msg.value("request_id").toInt();

        if (msgId > m_lastNotifiedMsgId)
            m_lastNotifiedMsgId = msgId;

        if (!notifiedRequests.contains(reqId)) {
            notifiedRequests.insert(reqId);
            emit newMessage(reqId, msg.value("sender_id").toInt());
        }

        if (!showedTray && m_tray && m_tray->isVisible()) {
            m_tray->showMessage("New Message", "You have a new message",
                                QSystemTrayIcon::NoIcon, 4000);
            showedTray = true;
        }
    }
}
