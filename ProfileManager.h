#ifndef PROFILEMANAGER_H
#define PROFILEMANAGER_H

#include <QObject>
#include <QString>
#include <QVariantMap>
#include "Databasemanager.h"

class ProfileManager : public QObject {
    Q_OBJECT

public:
    explicit ProfileManager(Databasemanager *db, QObject *parent = nullptr);
    Q_INVOKABLE int          getFollowingCount(int userId);
    Q_INVOKABLE int          getFollowersCount(int userId);
    Q_INVOKABLE QString      getMemberSince(int userId);
    Q_INVOKABLE QVariantList getFollowingList(int userId);
    Q_INVOKABLE QVariantList getFollowersList(int userId);
    Q_INVOKABLE bool verifyAdminPin(const QString &input);
    Q_INVOKABLE bool         sendAdminMessage(int adminId, int toUserId, const QString &subject, const QString &body);
    Q_INVOKABLE QVariantList getAdminMessages(int userId);
    Q_INVOKABLE bool         markAdminMessageRead(int messageId);
    Q_INVOKABLE int          getUnreadAdminMessages(int userId);
    Q_INVOKABLE QVariantList getAllUsersForAdmin();

    Q_INVOKABLE bool   updateLocation(int userId, double lat, double lng);
    Q_INVOKABLE double getDistanceKm(double lat1, double lng1, double lat2, double lng2);

    Q_INVOKABLE bool   blockUser(int blockerId, int blockedId);
    Q_INVOKABLE bool   unblockUser(int blockerId, int blockedId);
    Q_INVOKABLE bool   isBlocked(int blockerId, int blockedId);
    Q_INVOKABLE bool   reportUser(int reporterId, int reportedId,
                                const QString &reason, const QString &details);
    Q_INVOKABLE QVariantList getReports(int limit = 200);
    Q_INVOKABLE bool   updateReportStatus(int reportId, const QString &status);
    Q_INVOKABLE bool   isAdmin(int userId);
    Q_INVOKABLE int    getTotalUsers();
    Q_INVOKABLE int    getTotalReports();
    Q_INVOKABLE int    getTotalBlocks();
    Q_INVOKABLE QString getAvailabilityStatus(int userId);
    Q_INVOKABLE bool    setAvailabilityStatus(int userId, const QString &status);
    Q_INVOKABLE QString getCommStyle(int userId);
    Q_INVOKABLE bool    setCommStyle(int userId, const QString &style);
    Q_INVOKABLE QString getNotLookingFor(int userId);
    Q_INVOKABLE bool    setNotLookingFor(int userId, const QString &text);
    Q_INVOKABLE bool saveProfile(int userId, const QVariantMap &profileData);
    Q_INVOKABLE bool saveTraits(int userId, const QVariantMap &traitData);
    Q_INVOKABLE QVariantMap getProfile(int userId);
    Q_INVOKABLE QVariantMap getTraits(int userId);
    Q_INVOKABLE bool setMatchMode(int userId, const QString &mode);
    Q_INVOKABLE QString getMatchMode(int userId);

private:
    Databasemanager *m_db;
};

#endif
