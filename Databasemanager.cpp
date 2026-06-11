#include "Databasemanager.h"
#include <QSqlQuery>
#include <QSqlError>
#include <QDebug>
#include <QRandomGenerator>
#include <QCryptographicHash>
#include <QDateTime>
#include <QSqlRecord>
Databasemanager::Databasemanager() {}

Databasemanager::~Databasemanager() {
    closeDatabase();
}

bool Databasemanager::openDatabase(const QString &path, const QString &connectionName) {
    if (connectionName.isEmpty()) {
        m_db = QSqlDatabase::addDatabase("QSQLITE");
    } else {
        m_db = QSqlDatabase::addDatabase("QSQLITE", connectionName);
    }
    m_db.setDatabaseName(path);

    if (!m_db.open()) {
        qDebug() << "Failed to open database:" << m_db.lastError().text();
        return false;
    }


    // Performance and concurrency PRAGMAs
    QSqlQuery query(m_db);
    // WAL mode: allows readers and one writer to proceed concurrently —
    // without this the UI thread blocks whenever the worker thread writes.
    if (!query.exec("PRAGMA journal_mode=WAL;")) {
        qDebug() << "Failed to set WAL mode:" << query.lastError().text();
    }
    // busy_timeout: instead of returning SQLITE_BUSY immediately when another
    // connection holds a write lock, wait up to 3 seconds and retry.
    // This is the primary fix for the "Not Responding" freeze on chat open.
    query.exec("PRAGMA busy_timeout = 3000;");
    // Larger page cache (8 MB) keeps the messages table hot in memory
    // so repeated getMessages calls don't re-read from disk.
    query.exec("PRAGMA cache_size = -8192;");
    // synchronous=NORMAL is safe with WAL and significantly faster than FULL.
    query.exec("PRAGMA synchronous = NORMAL;");
    // Enable foreign keys
    if (!query.exec("PRAGMA foreign_keys = ON;")) {
        qDebug() << "Failed to enable foreign keys:" << query.lastError().text();
    }

    return true;
}

void Databasemanager::closeDatabase() {
    if (m_db.isOpen()) {
        m_db.close();
    }
}

QSqlDatabase& Databasemanager::db() {
    return m_db;
}

bool Databasemanager::createTables() {
    QSqlQuery query(m_db);

    // Users table
    if (!query.exec("CREATE TABLE IF NOT EXISTS users ("
                    "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                    "username TEXT NOT NULL UNIQUE, "
                    "password_hash TEXT NOT NULL, "
                    "salt TEXT NOT NULL, "
                    "created_at DATETIME DEFAULT CURRENT_TIMESTAMP"
                    ")")) {
        qDebug() << "Error creating users table:" << query.lastError().text();
        return false;
    }

    // Profiles table
    if (!query.exec("CREATE TABLE IF NOT EXISTS profiles ("
                    "user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE, "
                    "display_name TEXT, "
                    "age INTEGER, "
                    "gender TEXT, "
                    "bio TEXT, "
                    "image_path TEXT, "
                    "city TEXT, "
                    "latitude REAL, "
                    "longitude REAL, "
                    "match_mode TEXT NOT NULL DEFAULT 'similar'"
                    ")")) {
        qDebug() << "Error creating profiles table:" << query.lastError().text();
        return false;
    }

    // Traits table
    if (!query.exec("CREATE TABLE IF NOT EXISTS traits ("
                    "user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE, "
                    "introvertness INTEGER NOT NULL DEFAULT 50, "
                    "adventurous INTEGER NOT NULL DEFAULT 50, "
                    "career INTEGER NOT NULL DEFAULT 50, "
                    "tech INTEGER NOT NULL DEFAULT 50, "
                    "sports INTEGER NOT NULL DEFAULT 50, "
                    "arts INTEGER NOT NULL DEFAULT 50, "
                    "travel INTEGER NOT NULL DEFAULT 50"
                    ")")) {
        qDebug() << "Error creating traits table:" << query.lastError().text();
        return false;
    }

    // Interactions table
    if (!query.exec("CREATE TABLE IF NOT EXISTS interactions ("
                    "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                    "actor_id INTEGER NOT NULL REFERENCES users(id), "
                    "target_id INTEGER NOT NULL REFERENCES users(id), "
                    "action TEXT NOT NULL, "
                    "created_at DATETIME DEFAULT CURRENT_TIMESTAMP, "
                    "UNIQUE(actor_id, target_id)"
                    ")")) {
        qDebug() << "Error creating interactions table:" << query.lastError().text();
        return false;
    }

    // Matches table
    if (!query.exec("CREATE TABLE IF NOT EXISTS matches ("
                    "user_id INTEGER NOT NULL REFERENCES users(id), "
                    "match_user_id INTEGER NOT NULL REFERENCES users(id), "
                    "score REAL NOT NULL, "
                    "computed_at DATETIME DEFAULT CURRENT_TIMESTAMP, "
                    "PRIMARY KEY (user_id, match_user_id)"
                    ")")) {
        qDebug() << "Error creating matches table:" << query.lastError().text();
        return false;
    }

    // Sessions table
    if (!query.exec("CREATE TABLE IF NOT EXISTS sessions ("
                    "token TEXT PRIMARY KEY, "
                    "user_id INTEGER NOT NULL REFERENCES users(id), "
                    "created_at DATETIME DEFAULT CURRENT_TIMESTAMP, "
                    "expires_at DATETIME NOT NULL"
                    ")")) {
        qDebug() << "Error creating sessions table:" << query.lastError().text();
        return false;
    }

    // Chat requests table
    if (!query.exec("CREATE TABLE IF NOT EXISTS chat_requests ("
                    "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                    "from_user_id INTEGER NOT NULL REFERENCES users(id), "
                    "to_user_id INTEGER NOT NULL REFERENCES users(id), "
                    "status TEXT NOT NULL DEFAULT 'pending', "
                    "created_at DATETIME DEFAULT CURRENT_TIMESTAMP, "
                    "UNIQUE(from_user_id, to_user_id)"
                    ")")) {
        qDebug() << "Error creating chat_requests table:" << query.lastError().text();
        return false;
    }

    // Messages table
    if (!query.exec("CREATE TABLE IF NOT EXISTS messages ("
                    "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                    "request_id INTEGER NOT NULL REFERENCES chat_requests(id), "
                    "sender_id INTEGER NOT NULL REFERENCES users(id), "
                    "body TEXT NOT NULL, "
                    "sent_at DATETIME DEFAULT CURRENT_TIMESTAMP, "
                    "read_at DATETIME"
                    ")")) {
        qDebug() << "Error creating messages table:" << query.lastError().text();
        return false;
    }
    // ── Safely add notified column only if it does not exist yet ────────
    // Use a separate query object so any error here cannot taint the
    // shared `query` object used by the CREATE TABLE statements above.
    {
        QSqlQuery pragmaQ(m_db);
        pragmaQ.exec("PRAGMA table_info(chat_requests)");
        bool notifiedExists = false;
        while (pragmaQ.next()) {
            if (pragmaQ.value("name").toString() == "notified") {
                notifiedExists = true;
                break;
            }
        }
        if (!notifiedExists) {
            QSqlQuery alterQ(m_db);
            alterQ.exec("ALTER TABLE chat_requests ADD COLUMN notified INTEGER DEFAULT 0");
            alterQ.exec("UPDATE chat_requests SET notified = 0 WHERE notified IS NULL");
        }
    }

    // ── Adaptive weight table ─────────────────────────────────────────────
    // Use a fresh query so the notified-column check above cannot leave
    // `query` in an error state that would suppress this CREATE TABLE.
    {
        QSqlQuery wq(m_db);
        if (!wq.exec(
                "CREATE TABLE IF NOT EXISTS user_trait_weights ("
                "user_id       INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE, "
                "introvertness REAL NOT NULL DEFAULT 1.0, "
                "adventurous   REAL NOT NULL DEFAULT 1.0, "
                "career        REAL NOT NULL DEFAULT 1.0, "
                "tech          REAL NOT NULL DEFAULT 1.0, "
                "sports        REAL NOT NULL DEFAULT 1.0, "
                "arts          REAL NOT NULL DEFAULT 1.0, "
                "travel        REAL NOT NULL DEFAULT 1.0, "
                "updated_at    DATETIME DEFAULT CURRENT_TIMESTAMP"
                ")"
                )) {
            qDebug() << "Error creating user_trait_weights table:" << wq.lastError().text();
        } else {
            qDebug() << "user_trait_weights table ready";
        }
    }

    // ── Migrate profiles table — add new columns if they don't exist yet ──────
    // This is safe to run on every startup; ALTER TABLE is a no-op-equivalent
    // when caught and ignored for existing columns.
    {
        QSqlQuery pq(m_db);
        pq.exec("PRAGMA table_info(profiles)");
        QStringList existingCols;
        while (pq.next()) existingCols << pq.value("name").toString();

        struct ColDef { QString name, def; };
        const QList<ColDef> newCols = {
            { "availability_status", "TEXT DEFAULT 'available'" },
            { "comm_style",          "TEXT DEFAULT ''"          },
            { "not_looking_for",     "TEXT DEFAULT ''"          },
            { "last_location_update","DATETIME DEFAULT NULL"    }
        };

        // Migrate messages table — add message_type if missing
        QSqlQuery mq(m_db);
        mq.exec("PRAGMA table_info(messages)");
        bool msgTypeExists = false;
        while (mq.next()) {
            if (mq.value("name").toString() == "message_type") {
                msgTypeExists = true;
                break;
            }
        }
        if (!msgTypeExists) {
            QSqlQuery aq(m_db);
            aq.exec("ALTER TABLE messages ADD COLUMN message_type TEXT DEFAULT 'normal'");
            qDebug() << "Added message_type column to messages table";
        }
        for (const ColDef &c : newCols) {
            if (!existingCols.contains(c.name)) {
                QSqlQuery aq(m_db);
                aq.exec(QString("ALTER TABLE profiles ADD COLUMN %1 %2").arg(c.name, c.def));
            }
        }
    }

    // ── Performance indexes ───────────────────────────────────────────────
    // Without these every getMessages() and getUnreadCount() does a full
    // table scan, which blocks the UI thread and causes "Not Responding".
    {
        QSqlQuery iq(m_db);
        iq.exec("CREATE INDEX IF NOT EXISTS idx_messages_request_id "
                "ON messages(request_id)");
        iq.exec("CREATE INDEX IF NOT EXISTS idx_messages_request_read "
                "ON messages(request_id, read_at)");
        iq.exec("CREATE INDEX IF NOT EXISTS idx_chat_requests_to_user "
                "ON chat_requests(to_user_id, status)");
        iq.exec("CREATE INDEX IF NOT EXISTS idx_chat_requests_from_user "
                "ON chat_requests(from_user_id, to_user_id)");
    }

    // ── Blocks table ──────────────────────────────────────────────────────
    {
        QSqlQuery bq(m_db);
        bq.exec("CREATE TABLE IF NOT EXISTS blocks ("
                "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                "blocker_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, "
                "blocked_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, "
                "created_at DATETIME DEFAULT CURRENT_TIMESTAMP, "
                "UNIQUE(blocker_id, blocked_id))");
    }

    // ── Reports table ─────────────────────────────────────────────────────
    {
        QSqlQuery rq(m_db);
        rq.exec("CREATE TABLE IF NOT EXISTS reports ("
                "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                "reporter_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, "
                "reported_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, "
                "reason TEXT NOT NULL, "
                "details TEXT, "
                "status TEXT NOT NULL DEFAULT 'pending', "
                "created_at DATETIME DEFAULT CURRENT_TIMESTAMP)");
    }

    // ── Admin flag on users ───────────────────────────────────────────────
    {
        QSqlQuery aq(m_db);
        aq.exec("ALTER TABLE users ADD COLUMN is_admin INTEGER DEFAULT 0");
        aq.exec("UPDATE users SET is_admin = 1 WHERE id = 1");
    }
    // ── Admin messages table ──────────────────────────────────────────────
    {
        QSqlQuery amq(m_db);
        amq.exec("CREATE TABLE IF NOT EXISTS admin_messages ("
                 "id INTEGER PRIMARY KEY AUTOINCREMENT, "
                 "to_user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE, "
                 "from_admin_id INTEGER NOT NULL REFERENCES users(id), "
                 "subject TEXT NOT NULL DEFAULT '', "
                 "body TEXT NOT NULL, "
                 "is_read INTEGER DEFAULT 0, "
                 "created_at DATETIME DEFAULT CURRENT_TIMESTAMP)");
    }
    qDebug() << "All tables created successfully";
    return true;
}

bool Databasemanager::execQuery(const QString &sql, const QVariantList &bindings) {
    QSqlQuery query(m_db);
    query.prepare(sql);
    for (const QVariant &bind : bindings) {
        query.addBindValue(bind);
    }
    if (!query.exec()) {
        qDebug() << "Query error:" << query.lastError().text() << "SQL:" << sql;
        return false;
    }
    return true;
}

// Returns number of rows affected (-1 on error)
int Databasemanager::execQueryRows(const QString &sql, const QVariantList &bindings) {
    QSqlQuery query(m_db);
    query.prepare(sql);
    for (const QVariant &bind : bindings) {
        query.addBindValue(bind);
    }
    if (!query.exec()) {
        qDebug() << "Query error:" << query.lastError().text() << "SQL:" << sql;
        return -1;
    }
    return query.numRowsAffected();
}

QList<QVariantMap> Databasemanager::selectQuery(const QString &sql, const QVariantList &bindings) {
    QList<QVariantMap> results;
    QSqlQuery query(m_db);
    query.prepare(sql);
    for (const QVariant &bind : bindings) {
        query.addBindValue(bind);
    }
    if (!query.exec()) {
        qDebug() << "Select error:" << query.lastError().text();
        return results;
    }
    while (query.next()) {
        QVariantMap row;
        for (int i = 0; i < query.record().count(); ++i) {
            row[query.record().fieldName(i)] = query.value(i);
        }
        results.append(row);
    }
    return results;
}

QVariantMap Databasemanager::selectOne(const QString &sql, const QVariantList &bindings) {
    QList<QVariantMap> results = selectQuery(sql, bindings);
    return results.isEmpty() ? QVariantMap() : results.first();
}

// User operations
bool Databasemanager::createUser(const QString &username, const QString &passwordHash, const QString &salt) {
    return execQuery(
        "INSERT INTO users (username, password_hash, salt) VALUES (?, ?, ?)",
        {username, passwordHash, salt}
        );
}

QVariantMap Databasemanager::getUserByUsername(const QString &username) {
    return selectOne("SELECT * FROM users WHERE username = ?", {username});
}

QVariantMap Databasemanager::getUserById(int userId) {
    QList<QVariantMap> results = selectQuery(
        "SELECT * FROM users WHERE id = ?", {userId});
    return results.isEmpty() ? QVariantMap() : results.first();
}
// Profile operations
bool Databasemanager::createProfile(int userId, const QString &displayName, int age, const QString &gender,
                                    const QString &bio, const QString &imagePath, const QString &city,
                                    double latitude, double longitude, const QString &matchMode) {
    return execQuery(
        "INSERT INTO profiles (user_id, display_name, age, gender, bio, image_path, city, latitude, longitude, match_mode) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
        {userId, displayName, age, gender, bio, imagePath, city, latitude, longitude, matchMode}
        );
}

bool Databasemanager::updateProfile(int userId, const QString &displayName, int age, const QString &gender,
                                    const QString &bio, const QString &imagePath, const QString &city,
                                    double latitude, double longitude) {
    return execQuery(
        "UPDATE profiles SET display_name = ?, age = ?, gender = ?, bio = ?, image_path = ?, city = ?, "
        "latitude = ?, longitude = ? WHERE user_id = ?",
        {displayName, age, gender, bio, imagePath, city, latitude, longitude, userId}
        );
}

bool Databasemanager::deleteChatRequest(int fromUserId, int toUserId)
{
    return execQuery(
        "UPDATE chat_requests "
        "SET status = 'unfollowed' "
        "WHERE ((from_user_id = ? AND to_user_id = ?) "
        "OR (from_user_id = ? AND to_user_id = ?)) "
        "AND status != 'unfollowed'",
        {fromUserId, toUserId, toUserId, fromUserId}
        );
}
QVariantMap Databasemanager::getProfile(int userId) {
    return selectOne("SELECT * FROM profiles WHERE user_id = ?", {userId});
}

// Traits operations
bool Databasemanager::createTraits(int userId, int introvertness, int adventurous, int career, int tech,
                                   int sports, int arts, int travel) {
    return execQuery(
        "INSERT INTO traits (user_id, introvertness, adventurous, career, tech, sports, arts, travel) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
        {userId, introvertness, adventurous, career, tech, sports, arts, travel}
        );
}

bool Databasemanager::updateTraits(int userId, int introvertness, int adventurous, int career, int tech,
                                   int sports, int arts, int travel) {
    return execQuery(
        "UPDATE traits SET introvertness = ?, adventurous = ?, career = ?, tech = ?, sports = ?, "
        "arts = ?, travel = ? WHERE user_id = ?",
        {introvertness, adventurous, career, tech, sports, arts, travel, userId}
        );
}

QVariantMap Databasemanager::getTraits(int userId) {
    return selectOne("SELECT * FROM traits WHERE user_id = ?", {userId});
}

// Match mode
bool Databasemanager::setMatchMode(int userId, const QString &mode) {
    return execQuery("UPDATE profiles SET match_mode = ? WHERE user_id = ?", {mode, userId});
}

QString Databasemanager::getMatchMode(int userId) {
    QVariantMap profile = getProfile(userId);
    return profile.value("match_mode", "similar").toString();
}

// Session operations
bool Databasemanager::createSession(const QString &token, int userId, const QString &expiresAt) {
    return execQuery(
        "INSERT INTO sessions (token, user_id, expires_at) VALUES (?, ?, ?)",
        {token, userId, expiresAt}
        );
}

bool Databasemanager::deleteSession(const QString &token) {
    return execQuery("DELETE FROM sessions WHERE token = ?", {token});
}

QVariantMap Databasemanager::getSession(const QString &token) {
    return selectOne("SELECT * FROM sessions WHERE token = ?", {token});
}

bool Databasemanager::isSessionValid(const QString &token) {
    QVariantMap session = getSession(token);
    if (session.isEmpty()) return false;

    QString expiresAt = session.value("expires_at").toString();
    QDateTime expiry = QDateTime::fromString(expiresAt, Qt::ISODate);
    return expiry > QDateTime::currentDateTime();
}

// Interactions
bool Databasemanager::recordInteraction(int actorId, int targetId, const QString &action) {
    return execQuery(
        "INSERT OR REPLACE INTO interactions (actor_id, target_id, action) VALUES (?, ?, ?)",
        {actorId, targetId, action}
        );
}

QList<QVariantMap> Databasemanager::getInteractions(int userId) {
    return selectQuery(
        "SELECT * FROM interactions WHERE actor_id = ? ORDER BY created_at DESC",
        {userId}
        );
}
// Matches
bool Databasemanager::saveMatchScore(int userId, int matchUserId, double score) {
    return execQuery(
        "INSERT OR REPLACE INTO matches (user_id, match_user_id, score) VALUES (?, ?, ?)",
        {userId, matchUserId, score}
        );
}
QList<QVariantMap> Databasemanager::getRankedMatches(int userId, int limit) {
    return selectQuery(
        "SELECT m.score, m.match_user_id, "
        "COALESCE(p.display_name, u.username) as display_name, "
        "COALESCE(p.age, 0) as age, "
        "COALESCE(p.gender, '') as gender, "
        "COALESCE(p.bio, '') as bio, "
        "COALESCE(p.image_path, '') as image_path, "
        "COALESCE(p.city, '') as city, "
        "COALESCE(p.latitude, 0) as latitude, "
        "COALESCE(p.longitude, 0) as longitude, "
        "COALESCE(t.introvertness, 50) as introvertness, "
        "COALESCE(t.adventurous, 50) as adventurous, "
        "COALESCE(t.career, 50) as career, "
        "COALESCE(t.tech, 50) as tech, "
        "COALESCE(t.sports, 50) as sports, "
        "COALESCE(t.arts, 50) as arts, "
        "COALESCE(t.travel, 50) as travel, "
        "i.action AS interaction "
        "FROM matches m "
        "JOIN users u ON u.id = m.match_user_id "
        "LEFT JOIN profiles p ON p.user_id = m.match_user_id "
        "LEFT JOIN traits t ON t.user_id = m.match_user_id "
        "LEFT JOIN interactions i ON i.actor_id = ? AND i.target_id = m.match_user_id "
        "WHERE m.user_id = ? "
        "AND m.match_user_id NOT IN ("
        "  SELECT blocked_id FROM blocks WHERE blocker_id = ? "
        "  UNION "
        "  SELECT blocker_id FROM blocks WHERE blocked_id = ?"
        ") "
        "AND m.match_user_id NOT IN ("
        "  SELECT target_id FROM interactions WHERE actor_id = ? AND action IN ('like','decline')"
        ") "
        "ORDER BY m.score DESC LIMIT ?",
        {userId, userId, userId, userId, userId, limit}
        );
}

// Chat requests
bool Databasemanager::sendChatRequest(int fromUserId, int toUserId)
{
    if (getUserById(fromUserId).isEmpty() ||
        getUserById(toUserId).isEmpty()) {

        qDebug() << "sendChatRequest: one or both users not found"
                 << fromUserId << toUserId;

        return false;
    }

    QVariantMap existing = selectOne(
        "SELECT id, status FROM chat_requests "
        "WHERE from_user_id = ? AND to_user_id = ? "
        "ORDER BY id DESC LIMIT 1",
        {fromUserId, toUserId}
        );

    if (!existing.isEmpty()) {

        QString status = existing["status"].toString();

        // already active
        if (status == "pending" || status == "accepted") {

            qDebug() << "Chat request already exists with status:"
                     << status;

            return false;
        }

        // re-follow after unfollow/decline
        if (status == "unfollowed" || status == "declined") {

            return execQuery(
                "UPDATE chat_requests "
                "SET status = 'pending' "
                "WHERE id = ?",
                {existing["id"]}
                );
        }
    }

    // first request ever
    return execQuery(
        "INSERT INTO chat_requests "
        "(from_user_id, to_user_id, status) "
        "VALUES (?, ?, 'pending')",
        {fromUserId, toUserId}
        );
}

bool Databasemanager::answerChatRequest(int requestId, const QString &status) {
    return execQuery(
        "UPDATE chat_requests SET status = ? WHERE id = ?",
        {status, requestId}
        );
}
QList<QVariantMap> Databasemanager::getPendingRequests(int userId) {
    return selectQuery(
        "SELECT cr.id, cr.from_user_id, cr.status, cr.created_at, "
        "COALESCE(p.display_name, 'Unknown') as display_name, p.image_path "
        "FROM chat_requests cr "
        "LEFT JOIN profiles p ON p.user_id = cr.from_user_id "
        "WHERE cr.to_user_id = ? AND cr.status = 'pending' "
        "ORDER BY cr.created_at DESC",
        {userId}
        );
}

QList<QVariantMap> Databasemanager::getChatRequestsForUser(int userId) {
    return selectQuery(
        "SELECT cr.id, cr.from_user_id, cr.to_user_id, cr.status, cr.created_at, "
        "COALESCE(p1.display_name, 'Unknown') as from_name, p1.image_path as from_image, "
        "COALESCE(p2.display_name, 'Unknown') as to_name, p2.image_path as to_image "
        "FROM chat_requests cr "
        "LEFT JOIN profiles p1 ON p1.user_id = cr.from_user_id "
        "LEFT JOIN profiles p2 ON p2.user_id = cr.to_user_id "
        "WHERE cr.from_user_id = ? OR cr.to_user_id = ? "
        "ORDER BY cr.created_at DESC",
        {userId, userId}
        );
}

QString Databasemanager::getRequestStatus(int fromUserId, int toUserId)
{
    QVariantMap result = selectOne(
        "SELECT status "
        "FROM chat_requests "
        "WHERE ((from_user_id = ? AND to_user_id = ?) "
        "OR (from_user_id = ? AND to_user_id = ?)) "
        "ORDER BY id DESC "
        "LIMIT 1",
        {fromUserId, toUserId, toUserId, fromUserId}
        );

    if (result.isEmpty())
        return "none";

    return result.value("status").toString();
}

// Messages
bool Databasemanager::sendMessage(int requestId, int senderId, const QString &body) {
    // Always store message_type = 'normal' so the QML Loader's type check
    // (message_type === "roulette") works correctly. Storing NULL caused the
    // Loader to have no sourceComponent → zero-height delegates → layout crash.
    return execQuery(
        "INSERT INTO messages (request_id, sender_id, body, message_type) "
        "VALUES (?, ?, ?, 'normal')",
        {requestId, senderId, body}
        );
}

QList<QVariantMap> Databasemanager::getMessages(int requestId, int limit) {
    return selectQuery(
        "SELECT m.id, m.request_id, m.sender_id, m.body, m.sent_at, m.read_at, "
        "m.message_type, COALESCE(u.username, 'Love Roulette') AS sender_name "
        "FROM messages m "
        "LEFT JOIN users u ON u.id = m.sender_id "
        "WHERE m.request_id = ? "
        "ORDER BY m.sent_at ASC LIMIT ?",
        {requestId, limit}
        );
}

bool Databasemanager::markMessagesAsRead(int requestId, int readerId) {
    return execQuery(
        "UPDATE messages SET read_at = CURRENT_TIMESTAMP "
        "WHERE request_id = ? AND sender_id != ? AND read_at IS NULL",
        {requestId, readerId}
        );
}

bool Databasemanager::clearMessages(int requestId) {
    return execQuery(
        "DELETE FROM messages WHERE request_id = ?",
        {requestId}
        );
}

// ── Emotional Availability Status ────────────────────────────────────────────
// Stored in the profiles table as an extra column (added via ALTER TABLE if missing).
// Values: "available", "taking_it_slow", "not_looking", "open_to_talk"

QString Databasemanager::getAvailabilityStatus(int userId) {
    QVariantMap row = selectOne(
        "SELECT availability_status FROM profiles WHERE user_id = ?", {userId});
    return row.value("availability_status", "available").toString();
}

bool Databasemanager::setAvailabilityStatus(int userId, const QString &status) {
    return execQuery(
        "UPDATE profiles SET availability_status = ? WHERE user_id = ?",
        {status, userId});
}

// ── Communication Style ───────────────────────────────────────────────────────
// Stored in profiles table. Values: "texter", "caller", "voice_notes", "whatever"

QString Databasemanager::getCommStyle(int userId) {
    QVariantMap row = selectOne(
        "SELECT comm_style FROM profiles WHERE user_id = ?", {userId});
    return row.value("comm_style", "").toString();
}

bool Databasemanager::setCommStyle(int userId, const QString &style) {
    return execQuery(
        "UPDATE profiles SET comm_style = ? WHERE user_id = ?",
        {style, userId});
}

// ── "Not Looking For" ─────────────────────────────────────────────────────────
// Free-text or comma-separated tags stored in profiles table.

QString Databasemanager::getNotLookingFor(int userId) {
    QVariantMap row = selectOne(
        "SELECT not_looking_for FROM profiles WHERE user_id = ?", {userId});
    return row.value("not_looking_for", "").toString();
}

bool Databasemanager::setNotLookingFor(int userId, const QString &text) {
    return execQuery(
        "UPDATE profiles SET not_looking_for = ? WHERE user_id = ?",
        {text, userId});
}

// ── ML Adaptive Trait Weights ─────────────────────────────────────────────────

bool Databasemanager::updateTraitWeights(int userId,
                                         double introvertness, double adventurous,
                                         double career,       double tech,
                                         double sports,       double arts,
                                         double travel) {
    return execQuery(
        "INSERT INTO user_trait_weights "
        "(user_id, introvertness, adventurous, career, tech, sports, arts, travel, updated_at) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?, CURRENT_TIMESTAMP) "
        "ON CONFLICT(user_id) DO UPDATE SET "
        "introvertness = excluded.introvertness, "
        "adventurous   = excluded.adventurous, "
        "career        = excluded.career, "
        "tech          = excluded.tech, "
        "sports        = excluded.sports, "
        "arts          = excluded.arts, "
        "travel        = excluded.travel, "
        "updated_at    = CURRENT_TIMESTAMP",
        {userId, introvertness, adventurous, career, tech, sports, arts, travel});
}

// ── Unread message count across ALL accepted chats for a user ─────────────────

int Databasemanager::getUnreadMessageCount(int userId) {
    QVariantMap row = selectOne(
        "SELECT COUNT(*) AS cnt "
        "FROM messages m "
        "JOIN chat_requests cr ON cr.id = m.request_id "
        "WHERE cr.status = 'accepted' "
        "  AND m.sender_id != ? "
        "  AND m.read_at IS NULL "
        "  AND (cr.from_user_id = ? OR cr.to_user_id = ?)",
        {userId, userId, userId});
    return row.value("cnt", 0).toInt();
}
// ── Block / Report ────────────────────────────────────────────────────────────

bool Databasemanager::blockUser(int blockerId, int blockedId) {
    return execQuery(
        "INSERT OR IGNORE INTO blocks (blocker_id, blocked_id) VALUES (?, ?)",
        {blockerId, blockedId});
}

bool Databasemanager::unblockUser(int blockerId, int blockedId) {
    return execQuery(
        "DELETE FROM blocks WHERE blocker_id = ? AND blocked_id = ?",
        {blockerId, blockedId});
}

bool Databasemanager::isBlocked(int blockerId, int blockedId) {
    auto r = selectOne(
        "SELECT id FROM blocks WHERE blocker_id = ? AND blocked_id = ?",
        {blockerId, blockedId});
    return !r.isEmpty();
}

bool Databasemanager::reportUser(int reporterId, int reportedId,
                                 const QString &reason, const QString &details) {
    return execQuery(
        "INSERT INTO reports (reporter_id, reported_id, reason, details) VALUES (?, ?, ?, ?)",
        {reporterId, reportedId, reason, details});
}

QList<QVariantMap> Databasemanager::getReports(int limit) {
    return selectQuery(
        "SELECT r.id, r.reason, r.details, r.status, r.created_at, "
        "u1.username AS reporter_name, u2.username AS reported_name, "
        "p1.display_name AS reporter_display, p2.display_name AS reported_display, "
        "r.reporter_id, r.reported_id "
        "FROM reports r "
        "JOIN users u1 ON u1.id = r.reporter_id "
        "JOIN users u2 ON u2.id = r.reported_id "
        "LEFT JOIN profiles p1 ON p1.user_id = r.reporter_id "
        "LEFT JOIN profiles p2 ON p2.user_id = r.reported_id "
        "ORDER BY r.created_at DESC LIMIT ?",
        {limit});
}

QList<QVariantMap> Databasemanager::getBlockedUsers(int userId) {
    return selectQuery(
        "SELECT b.blocked_id, b.created_at, p.display_name, u.username "
        "FROM blocks b "
        "JOIN users u ON u.id = b.blocked_id "
        "LEFT JOIN profiles p ON p.user_id = b.blocked_id "
        "WHERE b.blocker_id = ?",
        {userId});
}

bool Databasemanager::updateReportStatus(int reportId, const QString &status) {
    return execQuery(
        "UPDATE reports SET status = ? WHERE id = ?",
        {status, reportId});
}

int Databasemanager::getTotalUsers() {
    auto r = selectOne("SELECT COUNT(*) as c FROM users", {});
    return r.value("c").toInt();
}

int Databasemanager::getTotalReports() {
    auto r = selectOne("SELECT COUNT(*) as c FROM reports", {});
    return r.value("c").toInt();
}

int Databasemanager::getTotalBlocks() {
    auto r = selectOne("SELECT COUNT(*) as c FROM blocks", {});
    return r.value("c").toInt();
}
int Databasemanager::getFollowingCount(int userId) {
    auto r = selectOne("SELECT COUNT(*) as c FROM interactions WHERE actor_id = ? AND action = 'like'", {userId});
    return r.value("c").toInt();
}

int Databasemanager::getFollowersCount(int userId) {
    auto r = selectOne("SELECT COUNT(*) as c FROM interactions WHERE target_id = ? AND action = 'like'", {userId});
    return r.value("c").toInt();
}

QString Databasemanager::getMemberSince(int userId) {
    auto r = selectOne("SELECT created_at FROM users WHERE id = ?", {userId});
    return r.value("created_at").toString();
}
bool Databasemanager::sendAdminMessage(int adminId, int toUserId,
                                       const QString &subject, const QString &body) {
    return execQuery(
        "INSERT INTO admin_messages (to_user_id, from_admin_id, subject, body) VALUES (?, ?, ?, ?)",
        {toUserId, adminId, subject, body});
}

QList<QVariantMap> Databasemanager::getAdminMessages(int userId) {
    return selectQuery(
        "SELECT am.id, am.subject, am.body, am.is_read, am.created_at, "
        "u.username AS from_name "
        "FROM admin_messages am "
        "JOIN users u ON u.id = am.from_admin_id "
        "WHERE am.to_user_id = ? ORDER BY am.created_at DESC",
        {userId});
}

bool Databasemanager::markAdminMessageRead(int messageId) {
    return execQuery("UPDATE admin_messages SET is_read = 1 WHERE id = ?", {messageId});
}

int Databasemanager::getUnreadAdminMessages(int userId) {
    auto r = selectOne(
        "SELECT COUNT(*) as c FROM admin_messages WHERE to_user_id = ? AND is_read = 0",
        {userId});
    return r.value("c").toInt();
}

QList<QVariantMap> Databasemanager::getAllUsersForAdmin() {
    return selectQuery(
        "SELECT u.id, u.username, u.created_at, u.is_admin, "
        "p.display_name, p.age, p.gender, p.city, "
        "COALESCE(msg.cnt, 0) as message_count, "
        "COALESCE(blk.cnt, 0) as block_count "
        "FROM users u "
        "LEFT JOIN profiles p ON p.user_id = u.id "
        "LEFT JOIN (SELECT sender_id, COUNT(*) as cnt FROM messages GROUP BY sender_id) msg ON msg.sender_id = u.id "
        "LEFT JOIN (SELECT blocker_id, COUNT(*) as cnt FROM blocks GROUP BY blocker_id) blk ON blk.blocker_id = u.id "
        "ORDER BY u.created_at DESC", {});
}
// ── Following / Followers / Member Since ─────────────────────────────────────






QList<QVariantMap> Databasemanager::getFollowingList(int userId) {
    return selectQuery(
        "SELECT i.target_id, i.created_at, "
        "COALESCE(p.display_name, u.username) as display_name, "
        "p.image_path, p.city, p.age "
        "FROM interactions i "
        "JOIN users u ON u.id = i.target_id "
        "LEFT JOIN profiles p ON p.user_id = i.target_id "
        "WHERE i.actor_id = ? AND i.action = 'like' "
        "ORDER BY i.created_at DESC", {userId});
}

QList<QVariantMap> Databasemanager::getFollowersList(int userId) {
    return selectQuery(
        "SELECT i.actor_id, i.created_at, "
        "COALESCE(p.display_name, u.username) as display_name, "
        "p.image_path, p.city, p.age "
        "FROM interactions i "
        "JOIN users u ON u.id = i.actor_id "
        "LEFT JOIN profiles p ON p.user_id = i.actor_id "
        "WHERE i.target_id = ? AND i.action = 'like' "
        "ORDER BY i.created_at DESC", {userId});
}
