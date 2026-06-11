    #ifndef AUTHMANAGER_H
#define AUTHMANAGER_H

#include <QObject>
#include <QString>
#include "Databasemanager.h"

class AuthManager : public QObject {
    Q_OBJECT

    Q_PROPERTY(int currentUserId READ currentUserId NOTIFY sessionChanged)
    Q_PROPERTY(bool loggedIn READ loggedIn NOTIFY sessionChanged)
    Q_PROPERTY(QString currentUsername READ currentUsername NOTIFY sessionChanged)

public:
    explicit AuthManager(Databasemanager *db, QObject *parent = nullptr);

    Q_INVOKABLE bool registerUser(const QString &username, const QString &password,
                                  const QString &displayName, int age, const QString &gender,
                                  const QString &bio, const QString &imagePath, const QString &city,
                                  int introvertness, int adventurous, int career, int tech,
                                  int sports, int arts, int travel, const QString &matchMode);
    Q_INVOKABLE bool login(const QString &username, const QString &password);
    Q_INVOKABLE void logout();

    int currentUserId() const;
    bool loggedIn() const;
    QString currentUsername() const;

signals:
    void sessionChanged();
    void loginFailed(const QString &reason);
    void registrationFailed(const QString &reason);

private:
    QString generateSalt();
    QString hashPassword(const QString &password, const QString &salt);
    QString generateToken();

    Databasemanager *m_db;
    int m_currentUserId = -1;
    QString m_currentUsername;
    QString m_sessionToken;
};

#endif
