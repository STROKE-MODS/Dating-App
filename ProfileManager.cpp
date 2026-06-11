#include "ProfileManager.h"
#include <QCryptographicHash>
#include <QDebug>
#include <QtMath>
ProfileManager::ProfileManager(Databasemanager *db, QObject *parent)
    : QObject(parent), m_db(db) {}

bool ProfileManager::saveProfile(int userId, const QVariantMap &profileData) {
    QString displayName = profileData.value("display_name").toString();
    int age = profileData.value("age").toInt();
    QString gender = profileData.value("gender").toString();
    QString bio = profileData.value("bio").toString();
    QString imagePath = profileData.value("image_path").toString();
    QString city = profileData.value("city").toString();
    double latitude = profileData.value("latitude", 0.0).toDouble();
    double longitude = profileData.value("longitude", 0.0).toDouble();

    QVariantMap existingProfile = m_db->getProfile(userId);
    if (existingProfile.isEmpty()) {
        // No profile exists - create one (shouldn't happen in normal flow)
        qDebug() << "No existing profile for user" << userId;
        return false;
    }

    return m_db->updateProfile(userId, displayName, age, gender, bio, imagePath, city, latitude, longitude);
}

bool ProfileManager::saveTraits(int userId, const QVariantMap &traitData) {
    int introvertness = traitData.value("introvertness", 50).toInt();
    int adventurous = traitData.value("adventurous", 50).toInt();
    int career = traitData.value("career", 50).toInt();
    int tech = traitData.value("tech", 50).toInt();
    int sports = traitData.value("sports", 50).toInt();
    int arts = traitData.value("arts", 50).toInt();
    int travel = traitData.value("travel", 50).toInt();

    return m_db->Databasemanager::updateTraits(userId, introvertness, adventurous, career, tech, sports, arts, travel);
}

QVariantMap ProfileManager::getProfile(int userId) {
    return m_db->getProfile(userId);
}

QVariantMap ProfileManager::getTraits(int userId) {
    return m_db->getTraits(userId);
}

bool ProfileManager::setMatchMode(int userId, const QString &mode) {
    return m_db->setMatchMode(userId, mode);
}

QString ProfileManager::getMatchMode(int userId) {
    return m_db->getMatchMode(userId);
}

QString ProfileManager::getAvailabilityStatus(int userId)
{ return m_db->getAvailabilityStatus(userId); }

bool ProfileManager::setAvailabilityStatus(int userId, const QString &status)
{ return m_db->setAvailabilityStatus(userId, status); }

QString ProfileManager::getCommStyle(int userId)
{ return m_db->getCommStyle(userId); }

bool ProfileManager::setCommStyle(int userId, const QString &style)
{ return m_db->setCommStyle(userId, style); }

QString ProfileManager::getNotLookingFor(int userId)
{ return m_db->getNotLookingFor(userId); }

bool ProfileManager::setNotLookingFor(int userId, const QString &text)
{ return m_db->setNotLookingFor(userId, text); }

// AFTER
bool ProfileManager::blockUser(int blockerId, int blockedId) {
    return m_db->blockUser(blockerId, blockedId);
}
bool ProfileManager::unblockUser(int blockerId, int blockedId) {
    return m_db->unblockUser(blockerId, blockedId);
}
bool ProfileManager::isBlocked(int blockerId, int blockedId) {
    return m_db->isBlocked(blockerId, blockedId);
}
bool ProfileManager::reportUser(int reporterId, int reportedId,
                                const QString &reason, const QString &details) {
    return m_db->reportUser(reporterId, reportedId, reason, details);
}
QVariantList ProfileManager::getReports(int limit) {
    QVariantList out;
    for (auto &m : m_db->getReports(limit)) out << m;
    return out;
}
bool ProfileManager::updateReportStatus(int reportId, const QString &status) {
    return m_db->updateReportStatus(reportId, status);
}
bool ProfileManager::isAdmin(int userId) {
    auto r = m_db->selectOne("SELECT is_admin FROM users WHERE id = ?", {userId});
    return r.value("is_admin", 0).toInt() == 1;
}
int ProfileManager::getTotalUsers()   { return m_db->getTotalUsers();   }
int ProfileManager::getTotalReports() { return m_db->getTotalReports(); }
int ProfileManager::getTotalBlocks()  { return m_db->getTotalBlocks();  }
int ProfileManager::getFollowingCount(int userId) { return m_db->getFollowingCount(userId); }
int ProfileManager::getFollowersCount(int userId) { return m_db->getFollowersCount(userId); }
QString ProfileManager::getMemberSince(int userId) { return m_db->getMemberSince(userId); }
bool ProfileManager::sendAdminMessage(int adminId, int toUserId,
                                      const QString &subject, const QString &body) {
    return m_db->sendAdminMessage(adminId, toUserId, subject, body);
}
QVariantList ProfileManager::getAdminMessages(int userId) {
    QVariantList out;
    for (auto &m : m_db->getAdminMessages(userId)) out << m;
    return out;
}
bool ProfileManager::markAdminMessageRead(int messageId) {
    return m_db->markAdminMessageRead(messageId);
}
int ProfileManager::getUnreadAdminMessages(int userId) {
    return m_db->getUnreadAdminMessages(userId);
}
QVariantList ProfileManager::getAllUsersForAdmin() {
    QVariantList out;
    for (auto &m : m_db->getAllUsersForAdmin()) out << m;
    return out;
}
bool ProfileManager::verifyAdminPin(const QString &input) {
    // Salt + input hashed with SHA-256
    // Default PIN: SmartMatch@Admin#2025
    // To change: update the hash below with sha256("SM_ADM_SALT" + newpin)
    const QString salt      = "SM_ADM_SALT";
    const QString validHash = "96c615a54f94d0e2ff2cd0c8781f0f91639ea2117877550d673041ef4d19eb12";
    QByteArray data = (salt + input).toUtf8();
    QString inputHash = QCryptographicHash::hash(data, QCryptographicHash::Sha256).toHex();
    return inputHash == validHash;
}
QVariantList ProfileManager::getFollowingList(int userId) {
    QVariantList out;
    for (auto &m : m_db->getFollowingList(userId)) out << m;
    return out;
}
QVariantList ProfileManager::getFollowersList(int userId) {
    QVariantList out;
    for (auto &m : m_db->getFollowersList(userId)) out << m;
    return out;
}
bool ProfileManager::updateLocation(int userId, double lat, double lng) {
    return m_db->execQuery(
        "UPDATE profiles SET latitude = ?, longitude = ?, last_location_update = CURRENT_TIMESTAMP WHERE user_id = ?",
        {lat, lng, userId});
}

double ProfileManager::getDistanceKm(double lat1, double lng1, double lat2, double lng2) {
    // Haversine formula
    const double R = 6371.0;
    double dLat = qDegreesToRadians(lat2 - lat1);
    double dLng = qDegreesToRadians(lng2 - lng1);
    double a = qSin(dLat/2) * qSin(dLat/2) +
               qCos(qDegreesToRadians(lat1)) * qCos(qDegreesToRadians(lat2)) *
                   qSin(dLng/2) * qSin(dLng/2);
    double c = 2 * qAtan2(qSqrt(a), qSqrt(1-a));
    return R * c;
}
