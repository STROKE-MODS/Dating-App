#include "ChatManager.h"
#include "DatabaseWorker.h"
#include <QDebug>

ChatManager::ChatManager(Databasemanager *db, DatabaseWorker *worker, QObject *parent)
    : QObject(parent), m_db(db), m_worker(worker)
{
    // Forward signals from DatabaseWorker to QML layer
    if (m_worker) {
        connect(m_worker, &DatabaseWorker::messagesReady,
                this, &ChatManager::messagesReady,
                Qt::QueuedConnection);

        // BUG FIX: Wire messageSent so newMessage() fires after an async send.
        // Without this, the UI never reloads after the user sends a message
        // (the worker wrote to DB and emitted messageSent, but nobody listened).
        connect(m_worker, &DatabaseWorker::messageSent,
                this, [this](int requestId, bool ok) {
                    if (ok) emit newMessage(requestId);
                },
                Qt::QueuedConnection);
    }
}

int ChatManager::sendChatRequest(int fromUserId, int toUserId) {
    if (fromUserId <= 0 || toUserId <= 0) {
        qDebug() << "sendChatRequest: invalid user IDs" << fromUserId << toUserId;
        return -1;
    }
    if (fromUserId == toUserId) {
        qDebug() << "sendChatRequest: cannot send request to self";
        return -1;
    }
    QString status = m_db->getRequestStatus(fromUserId, toUserId);
    if (status == "pending" || status == "accepted") {
        qDebug() << "Chat request already exists with status:" << status;
        return -1;
    }
    qDebug() << "Attempting chat request insert: from" << fromUserId << "to" << toUserId;
    bool success = m_db->sendChatRequest(fromUserId, toUserId);
    if (!success) {
        qDebug() << "Failed to send chat request";
        return -1;
    }
    QList<QVariantMap> requests = m_db->selectQuery(
        "SELECT id FROM chat_requests WHERE from_user_id = ? AND to_user_id = ?",
        {fromUserId, toUserId});
    if (!requests.isEmpty()) {
        int requestId = requests.first().value("id").toInt();
        emit chatRequestSent(requestId);
        return requestId;
    }
    return -1;
}

bool ChatManager::answerRequest(int requestId, bool accept) {
    QString status = accept ? "accepted" : "declined";
    bool success = m_db->answerChatRequest(requestId, status);
    if (success) {
        emit chatRequestAnswered(requestId, accept);
    }
    return success;
}

// Forward async sendMessage to DatabaseWorker if available
bool ChatManager::sendMessage(int requestId, int senderId, const QString &body) {
    if (m_worker) {
        // Use queued connection to ensure execution in worker thread
        QMetaObject::invokeMethod(m_worker, "sendMessage", Qt::QueuedConnection,
                                  Q_ARG(int, requestId), Q_ARG(int, senderId), Q_ARG(QString, body));
        // Optimistically assume success; actual result will be emitted via a signal later.
        return true;
    }
    // Fallback to synchronous DB call
    if (body.trimmed().isEmpty()) {
        return false;
    }
    bool success = m_db->sendMessage(requestId, senderId, body);
    if (success) {
        emit newMessage(requestId);
    }
    return success;
}

// Async request – delegated to DatabaseWorker
void ChatManager::requestMessages(int requestId, int limit)
{
    if (!m_worker) {
        // Fallback to synchronous call if worker is missing
        QVariantList msgs = getMessages(requestId, limit);
        emit messagesReady(requestId, msgs);
        return;
    }
    // Invoke the worker's getMessages slot in its own thread
    QMetaObject::invokeMethod(m_worker, "getMessages", Qt::QueuedConnection,
                              Q_ARG(int, requestId), Q_ARG(int, limit));
}

// Existing synchronous method kept for compatibility
QVariantList ChatManager::getMessages(int requestId, int limit)
{
    QList<QVariantMap> messages = m_db->getMessages(requestId, limit);
    QVariantList result;
    for (const QVariantMap &msg : messages) {
        result.append(msg);
    }
    return result;
}


QVariantList ChatManager::getPendingRequests(int userId) {
    QList<QVariantMap> requests = m_db->getPendingRequests(userId);
    QVariantList result;
    for (const QVariantMap &req : requests) {
        result.append(req);
    }
    return result;
}

QString ChatManager::requestStatus(int fromUserId, int toUserId) {
    return m_db->getRequestStatus(fromUserId, toUserId);
}

QVariantList ChatManager::getChatRequestsForUser(int userId) {
    QVariantList result;
    for (const QVariantMap &row : m_db->getChatRequestsForUser(userId)) {
        result.append(row);
    }
    return result;
}

int ChatManager::getRequestId(int fromUserId, int toUserId) {
    QList<QVariantMap> requests = m_db->selectQuery(
        "SELECT id FROM chat_requests WHERE "
        "((from_user_id = ? AND to_user_id = ?) OR (from_user_id = ? AND to_user_id = ?)) "
        "AND status = 'accepted'",
        {fromUserId, toUserId, toUserId, fromUserId});
    if (requests.isEmpty()) return -1;
    return requests.first().value("id").toInt();
}

bool ChatManager::unfollowUser(int fromUserId, int toUserId) {
    return m_db->deleteChatRequest(fromUserId, toUserId);
}

bool ChatManager::clearMessages(int requestId) {
    return m_db->clearMessages(requestId);
}

int ChatManager::getUnreadCount(int requestId, int readerId) {
    QVariantMap row = m_db->selectOne(
        "SELECT COUNT(*) AS cnt FROM messages "
        "WHERE request_id = ? AND sender_id != ? AND read_at IS NULL",
        {requestId, readerId});
    return row.value("cnt", 0).toInt();
}
bool ChatManager::markMessagesAsRead(int requestId, int readerId) {
    if (m_worker) {
        // Run on the worker thread — this is a DB write and must not block the UI
        QMetaObject::invokeMethod(m_worker, "markMessagesAsRead", Qt::QueuedConnection,
                                  Q_ARG(int, requestId), Q_ARG(int, readerId));
        return true;
    }
    return m_db->markMessagesAsRead(requestId, readerId);
}
