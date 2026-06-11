#ifndef CHATMANAGER_H
#define CHATMANAGER_H

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include "Databasemanager.h"
#include "DatabaseWorker.h"

class ChatManager : public QObject {
    Q_OBJECT

public:
    explicit ChatManager(Databasemanager *db, DatabaseWorker *worker, QObject *parent = nullptr);
    Q_INVOKABLE int getUnreadCount(int requestId, int readerId);
    Q_INVOKABLE bool unfollowUser(int fromUserId, int toUserId);
    Q_INVOKABLE int sendChatRequest(int fromUserId, int toUserId);
    Q_INVOKABLE bool answerRequest(int requestId, bool accept);
    Q_INVOKABLE bool sendMessage(int requestId, int senderId, const QString &body);
    // Async API – request messages will be delivered via messagesReady signal
    Q_INVOKABLE void requestMessages(int requestId, int limit = 100);
    Q_INVOKABLE QVariantList getMessages(int requestId, int limit = 100); // kept for compatibility
    Q_INVOKABLE QVariantList getPendingRequests(int userId);
    Q_INVOKABLE QString requestStatus(int fromUserId, int toUserId);
    Q_INVOKABLE QVariantList getChatRequestsForUser(int userId);
    Q_INVOKABLE int getRequestId(int fromUserId, int toUserId);
    Q_INVOKABLE bool clearMessages(int requestId);
    Q_INVOKABLE bool markMessagesAsRead(int requestId, int readerId);

signals:
    void chatRequestSent(int requestId);
    void chatRequestAnswered(int requestId, bool accepted);
    void newMessage(int requestId);
    // Async result signal
    void messagesReady(int requestId, const QVariantList &messages);

private:
    Databasemanager *m_db;
    DatabaseWorker *m_worker;
};

#endif
