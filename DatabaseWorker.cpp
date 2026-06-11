#include "DatabaseWorker.h"
#include "Databasemanager.h"
#include <QDebug>
#include <QThread>

DatabaseWorker::DatabaseWorker(const QString &dbPath, QObject *parent)
    : QObject(parent), m_dbPath(dbPath), m_db(nullptr)
{
}

DatabaseWorker::~DatabaseWorker()
{
    if (m_db) {
        delete m_db;
    }
}

void DatabaseWorker::init()
{
    m_db = new Databasemanager();
    QString connectionName = QString("worker_conn_%1").arg(reinterpret_cast<quintptr>(QThread::currentThreadId()));
    if (!m_db->openDatabase(m_dbPath, connectionName)) {
        qWarning() << "DatabaseWorker: failed to open database connection:" << connectionName;
    } else {
        qDebug() << "DatabaseWorker: database connection opened successfully:" << connectionName;
        emit workerReady();
    }
}

void DatabaseWorker::getMessages(int requestId, int limit)
{

    if (!m_db) {

        emit messagesReady(requestId, QVariantList());
        return;
    }



    QList<QVariantMap> rawMsgs = m_db->getMessages(requestId, limit);



    QVariantList msgs;
    for (const QVariantMap &msg : rawMsgs)
        msgs.append(msg);



    emit messagesReady(requestId, msgs);


}

void DatabaseWorker::sendMessage(int requestId, int senderId, const QString &body)
{
    if (!m_db) {
        qWarning() << "DatabaseWorker: m_db is null in sendMessage";
        emit messageSent(requestId, false);
        return;
    }
    bool ok = m_db->sendMessage(requestId, senderId, body);
    emit messageSent(requestId, ok);
}

void DatabaseWorker::markMessagesAsRead(int requestId, int readerId)
{
    if (!m_db) {
        qWarning() << "DatabaseWorker: m_db is null in markMessagesAsRead";
        emit messagesMarkedRead(requestId, false);
        return;
    }
    bool ok = m_db->markMessagesAsRead(requestId, readerId);
    emit messagesMarkedRead(requestId, ok);
}

void DatabaseWorker::getUnreadCount(int requestId, int readerId)
{
    if (!m_db) {
        qWarning() << "DatabaseWorker: m_db is null in getUnreadCount";
        emit unreadCountReady(requestId, 0);
        return;
    }
    QVariantMap row = m_db->selectOne(
        "SELECT COUNT(*) AS cnt FROM messages "
        "WHERE request_id = ? AND sender_id != ? AND read_at IS NULL",
        {requestId, readerId});
    int cnt = row.value("cnt", 0).toInt();
    emit unreadCountReady(requestId, cnt);
}
