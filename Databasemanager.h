    #ifndef DATABASEMANAGER_H
    #define DATABASEMANAGER_H
    #include <QSqlDatabase>
    #include <QString>
    #include <QVariantList>
    #include <QVariantMap>
    #include <QSqlQuery>

    class Databasemanager {
    private:
        QSqlDatabase m_db;
    public:
        explicit Databasemanager();
        ~Databasemanager();
        bool openDatabase(const QString &path = "smartmatch.db", const QString &connectionName = QString());
        void closeDatabase();
        bool createTables();
        QSqlDatabase& db();

        // Emotional Availability Status
        QString getAvailabilityStatus(int userId);
        bool    setAvailabilityStatus(int userId, const QString &status);

        // Communication Style
        QString getCommStyle(int userId);
        bool    setCommStyle(int userId, const QString &style);

        // "Not Looking For" field
        QString getNotLookingFor(int userId);
        bool    setNotLookingFor(int userId, const QString &text);

        // Unread message count (Feature 6)
        int getUnreadMessageCount(int userId);


        // Generic query helpers
        bool execQuery(const QString &sql, const QVariantList &bindings = {});
        int  execQueryRows(const QString &sql, const QVariantList &bindings = {});
        QList<QVariantMap> selectQuery(const QString &sql, const QVariantList &bindings = {});
        QVariantMap selectOne(const QString &sql, const QVariantList &bindings = {});

        // User operations
        bool createUser(const QString &username, const QString &passwordHash, const QString &salt);
        QVariantMap getUserByUsername(const QString &username);
        QVariantMap getUserById(int userId);

        // Profile operations
        bool createProfile(int userId, const QString &displayName, int age, const QString &gender,
                           const QString &bio, const QString &imagePath, const QString &city,
                           double latitude, double longitude, const QString &matchMode);
        bool updateProfile(int userId, const QString &displayName, int age, const QString &gender,
                           const QString &bio, const QString &imagePath, const QString &city,
                           double latitude, double longitude);
        QVariantMap getProfile(int userId);

        // Traits operations
        bool createTraits(int userId, int introvertness, int adventurous, int career, int tech,
                          int sports, int arts, int travel);
        bool updateTraits(int userId, int introvertness, int adventurous, int career, int tech,
                          int sports, int arts, int travel);
        QVariantMap getTraits(int userId);

        // ML adaptive weights (double precision)
        bool updateTraitWeights(int userId, double introvertness, double adventurous, double career,
                                double tech, double sports, double arts, double travel);

        // Match mode
        bool setMatchMode(int userId, const QString &mode);
        QString getMatchMode(int userId);

        // Session operations
        bool createSession(const QString &token, int userId, const QString &expiresAt);
        bool deleteSession(const QString &token);
        QVariantMap getSession(const QString &token);
        bool isSessionValid(const QString &token);

        // Interactions
        bool recordInteraction(int actorId, int targetId, const QString &action);
        QList<QVariantMap> getInteractions(int userId);

        // Matches
        bool saveMatchScore(int userId, int matchUserId, double score);
        QList<QVariantMap> getRankedMatches(int userId, int limit = 50);

        // Chat requests
        bool sendChatRequest(int fromUserId, int toUserId);
        bool answerChatRequest(int requestId, const QString &status);
        QList<QVariantMap> getPendingRequests(int userId);
        QList<QVariantMap> getChatRequestsForUser(int userId);
        QString getRequestStatus(int fromUserId, int toUserId);
        bool deleteChatRequest(int fromUserId, int toUserId);

        // Messages
        // Block / Report
        bool blockUser(int blockerId, int blockedId);
        bool unblockUser(int blockerId, int blockedId);
        bool isBlocked(int blockerId, int blockedId);
        bool reportUser(int reporterId, int reportedId, const QString &reason, const QString &details);
        QList<QVariantMap> getReports(int limit = 200);
        QList<QVariantMap> getBlockedUsers(int userId);
        bool updateReportStatus(int reportId, const QString &status);
        int  getTotalUsers();
        int  getTotalReports();
        int  getTotalBlocks();
        bool sendMessage(int requestId, int senderId, const QString &body);
        QList<QVariantMap> getMessages(int requestId, int limit = 100);
        bool markMessagesAsRead(int requestId, int readerId);
        bool clearMessages(int requestId);
        int     getFollowingCount(int userId);
        int     getFollowersCount(int userId);
        QString getMemberSince(int userId);
        bool sendAdminMessage(int adminId, int toUserId, const QString &subject, const QString &body);
        QList<QVariantMap> getAdminMessages(int userId);
        bool markAdminMessageRead(int messageId);
        int  getUnreadAdminMessages(int userId);
        QList<QVariantMap> getAllUsersForAdmin();
        // REMOVE these duplicates — keep only one set
        QList<QVariantMap> getFollowingList(int userId);
        QList<QVariantMap> getFollowersList(int userId);
    };
    #endif
