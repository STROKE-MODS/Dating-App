#pragma once

#include <QObject>
#include <QtConcurrent>
#include <QVariantList>
#include <QVariantMap>

class Databasemanager;

class DatabaseWorker : public QObject {
    Q_OBJECT
public:
    explicit DatabaseWorker(const QString &dbPath = "smartmatch.db", QObject *parent = nullptr);
    ~DatabaseWorker();

public slots:
    void init();
    // Async calls (will be invoked via QueuedConnection)
    void getMessages(int requestId, int limit = 100);
    void sendMessage(int requestId, int senderId, const QString &body);
    void markMessagesAsRead(int requestId, int readerId);
    void getUnreadCount(int requestId, int readerId);

signals:
    void workerReady();   // emitted once init() successfully opens the DB
    void messagesReady(int requestId, const QVariantList &messages);
    void messageSent(int requestId, bool ok);
    void messagesMarkedRead(int requestId, bool ok);
    void unreadCountReady(int requestId, int count);

private:
    QString m_dbPath;
    Databasemanager *m_db;
};
