#include "AuthManager.h"
#include <QRandomGenerator>
#include <QCryptographicHash>
#include <QDebug>
#include <QDateTime>

AuthManager::AuthManager(Databasemanager *db, QObject *parent)
    : QObject(parent), m_db(db) {}

QString AuthManager::generateSalt() {
    QByteArray saltBytes(16, 0);
        for (int i = 0; i < 16; ++i)
                saltBytes[i] = char(QRandomGenerator::global()->bounded(256));
        return saltBytes.toHex();
}

QString AuthManager::hashPassword(const QString &password, const QString &salt) {
    QByteArray data = password.toUtf8() + salt.toUtf8();
    QByteArray hashed = QCryptographicHash::hash(data, QCryptographicHash::Sha256);
    return hashed.toHex();
}

QString AuthManager::generateToken() {
    QByteArray bytes(32, 0);
    auto *rng = QRandomGenerator::global();

    for (int i = 0; i < bytes.size(); ++i)
        bytes[i] = static_cast<char>(rng->bounded(256));

    return bytes.toHex();
}
bool AuthManager::registerUser(const QString &username, const QString &password,
                              const QString &displayName, int age, const QString &gender,
                              const QString &bio, const QString &imagePath, const QString &city,
                              int introvertness, int adventurous, int career, int tech,
                              int sports, int arts, int travel, const QString &matchMode) {
    if (username.isEmpty() || password.isEmpty()) {
        emit registrationFailed("Username and password are required");
        return false;
    }

    // Check if username already exists
    QVariantMap existingUser = m_db->getUserByUsername(username);
    if (!existingUser.isEmpty()) {
        emit registrationFailed("Username already exists");
        return false;
    }

    QString salt = generateSalt();
    QString hashedPassword = hashPassword(password, salt);

    // Create user
    if (!m_db->createUser(username, hashedPassword, salt)) {
        emit registrationFailed("Failed to create user");
        return false;
    }

    // Get the user ID
    QVariantMap newUser = m_db->getUserByUsername(username);
    int userId = newUser.value("id").toInt();

    // Create profile
    if (!m_db->createProfile(userId, displayName, age, gender, bio, imagePath, city, 0, 0, matchMode)) {
        emit registrationFailed("Failed to create profile");
        return false;
    }

    // Create traits
    if (!m_db->createTraits(userId, introvertness, adventurous, career, tech, sports, arts, travel)) {
        emit registrationFailed("Failed to create traits");
        return false;
    }

    qDebug() << "User registered successfully:" << username << "ID:" << userId;
    return true;
}

bool AuthManager::login(const QString &username, const QString &password) {
    if (username.isEmpty() || password.isEmpty()) {
        emit loginFailed("Username and password are required");
        return false;
    }

    QVariantMap user = m_db->getUserByUsername(username);
    if (user.isEmpty()) {
        emit loginFailed("User not found");
        return false;
    }

    QString storedSalt = user.value("salt").toString();
    QString storedHash = user.value("password_hash").toString();
    QString inputHash = hashPassword(password, storedSalt);

    if (inputHash != storedHash) {
        emit loginFailed("Incorrect password");
        return false;
    }

    // Generate session token
    m_sessionToken = generateToken();
    m_currentUserId = user.value("id").toInt();
    m_currentUsername = username;

    // Calculate expiry (8 hours from now)
    QDateTime expires = QDateTime::currentDateTime().addSecs(8 * 3600);
    QString expiresAt = expires.toString(Qt::ISODate);

    // Create session in database
    if (!m_db->createSession(m_sessionToken, m_currentUserId, expiresAt)) {
        qDebug() << "Failed to create session in database";
    }

    qDebug() << "User logged in:" << username << "ID:" << m_currentUserId;
    emit sessionChanged();
    return true;
}

void AuthManager::logout() {
    if (m_currentUserId != -1) {
        // Delete session from database
        if (!m_sessionToken.isEmpty()) {
            m_db->deleteSession(m_sessionToken);
        }

        qDebug() << "User logged out:" << m_currentUsername << "ID:" << m_currentUserId;
        m_currentUserId = -1;
        m_currentUsername.clear();
        m_sessionToken.clear();
        emit sessionChanged();
    }
}

int AuthManager::currentUserId() const {
    return m_currentUserId;
}

bool AuthManager::loggedIn() const {
    return m_currentUserId != -1;
}

QString AuthManager::currentUsername() const {
    return m_currentUsername;
}
