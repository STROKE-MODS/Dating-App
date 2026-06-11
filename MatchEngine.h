#ifndef MATCHENGINE_H
#define MATCHENGINE_H
#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QVector>
#include "Databasemanager.h"
#include <QThread>

class MatchEngine : public QObject {
    Q_OBJECT

public:
    explicit MatchEngine(Databasemanager *db, QObject *parent = nullptr);
    Q_INVOKABLE void refreshMatches(int userId);
    // Runs refreshMatches on a background thread with its own DB connection.
    // Emits matchesRefreshed(userId) on the main thread when done.
    void refreshMatchesAsync(int userId, const QString &dbPath);
    Q_INVOKABLE QVariantList getRankedMatches(int userId, int limit = 50);
    Q_INVOKABLE void recordInteraction(int actorId, int targetId, const QString &action);
    Q_INVOKABLE double calculateMatchScore(int userId, int targetId);

signals:
    void mutualMatchDetected(int userId1, int userId2);
    void matchesRefreshed(int userId);

private:
    // Core scoring
    double cosineSimilarity(const QVector<double> &a, const QVector<double> &b);
    QVector<double> getTraitVector(int userId);

    // Adaptive weight learning
    void updateAdaptiveWeights(int userId);
    QVector<double> loadWeights(int userId);

    // Match computation
    void computeMatches(int userId);
    double scoreCandidate(const QVector<double> &userVec,
                          const QVector<double> &candidateVec,
                          const QVector<double> &weights,
                          const QString &mode);

    Databasemanager *m_db;
    static const QStringList TRAITS;
    static const int N_TRAITS = 7;
    static const double LEARNING_RATE;
};

#endif
