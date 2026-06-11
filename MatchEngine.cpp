#include "MatchEngine.h"
#include <QtMath>
#include <QDebug>
#include <QSqlQuery>
#include <QCoreApplication>
#include <algorithm>
#include <numeric>

const QStringList MatchEngine::TRAITS = {
    "introvertness","adventurous","career","tech","sports","arts","travel"
};
const double MatchEngine::LEARNING_RATE = 0.05;

MatchEngine::MatchEngine(Databasemanager *db, QObject *parent)
    : QObject(parent), m_db(db) {}

QVector<double> MatchEngine::getTraitVector(int userId) {
    QVariantMap t = m_db->getTraits(userId);
    QVector<double> v(N_TRAITS);
    for (int i = 0; i < N_TRAITS; ++i)
        v[i] = t.value(TRAITS[i], 50).toDouble() / 100.0;
    return v;
}

double MatchEngine::cosineSimilarity(const QVector<double> &a, const QVector<double> &b) {
    double dot = 0, magA = 0, magB = 0;
    for (int i = 0; i < a.size(); ++i) {
        dot  += a[i] * b[i];
        magA += a[i] * a[i];
        magB += b[i] * b[i];
    }
    magA = qSqrt(magA); magB = qSqrt(magB);
    return (magA > 0 && magB > 0) ? dot / (magA * magB) : 0.0;
}

QVector<double> MatchEngine::loadWeights(int userId) {
    QList<QVariantMap> rows = m_db->selectQuery(
        "SELECT introvertness,adventurous,career,tech,sports,arts,travel "
        "FROM user_trait_weights WHERE user_id = ?",
        {userId});
    QVector<double> w(N_TRAITS, 1.0);

    if (!rows.isEmpty()) {
        const QVariantMap &r = rows.first();
        for (int i = 0; i < N_TRAITS; ++i)
            w[i] = r.value(TRAITS[i], 1.0).toDouble();
    } else {
        m_db->execQuery(
            "INSERT OR IGNORE INTO user_trait_weights "
            "(user_id,introvertness,adventurous,career,tech,sports,arts,travel) "
            "VALUES (?,1.0,1.0,1.0,1.0,1.0,1.0,1.0)",
            {userId});
    }
    return w;
}

void MatchEngine::updateAdaptiveWeights(int userId) {
    QVector<double> w = loadWeights(userId);
    QVector<double> userVec = getTraitVector(userId);
    QString mode = m_db->getMatchMode(userId);

    QList<QVariantMap> interactions = m_db->selectQuery(
        "SELECT target_id, action FROM interactions "
        "WHERE actor_id = ? ORDER BY created_at DESC LIMIT 200",
        {userId});

    if (interactions.isEmpty()) return;

    QVector<double> grad(N_TRAITS, 0.0);
    int count = 0;

    for (const auto &inter : std::as_const(interactions)) {
        int targetId   = inter.value("target_id").toInt();
        QString action = inter.value("action").toString();
        if (action != "like" && action != "decline") continue;

        QVector<double> tv = getTraitVector(targetId);
        double sign = (action == "like") ? +1.0 : -1.0;

        for (int i = 0; i < N_TRAITS; ++i) {
            double diff   = qAbs(userVec[i] - tv[i]);
            double signal = (mode == "similar") ? (1.0 - diff) : diff;
            grad[i] += sign * signal;
        }
        ++count;
    }

    if (count == 0) return;

    for (int i = 0; i < N_TRAITS; ++i) {
        grad[i] /= count;
        w[i] += LEARNING_RATE * grad[i];
        w[i]  = qMax(0.1, qMin(5.0, w[i]));
    }

    int rowsChanged = m_db->execQueryRows(
        "UPDATE user_trait_weights "
        "SET introvertness=?,adventurous=?,career=?,tech=?,sports=?,arts=?,travel=?, "
        "    updated_at=CURRENT_TIMESTAMP "
        "WHERE user_id=?",
        { w[0], w[1], w[2], w[3], w[4], w[5], w[6], userId });

    if (rowsChanged <= 0) {
        m_db->execQuery(
            "INSERT OR IGNORE INTO user_trait_weights "
            "(user_id,introvertness,adventurous,career,tech,sports,arts,travel,updated_at) "
            "VALUES (?,?,?,?,?,?,?,?,CURRENT_TIMESTAMP)",
            { userId, w[0], w[1], w[2], w[3], w[4], w[5], w[6] });
    }

    qDebug() << "Weights updated for user" << userId
             << "→" << w[0] << w[1] << w[2] << w[3] << w[4] << w[5] << w[6];
}

double MatchEngine::scoreCandidate(const QVector<double> &userVec,
                                   const QVector<double> &candidateVec,
                                   const QVector<double> &weights,
                                   const QString &mode)
{
    if (mode == "similar") {
        QVector<double> wu(N_TRAITS), wc(N_TRAITS);
        for (int i = 0; i < N_TRAITS; ++i) {
            wu[i] = userVec[i]      * weights[i];
            wc[i] = candidateVec[i] * weights[i];
        }
        return cosineSimilarity(wu, wc);
    } else {
        double weightedDist = 0.0, totalWeight = 0.0;
        for (int i = 0; i < N_TRAITS; ++i) {
            weightedDist += weights[i] * qAbs(userVec[i] - candidateVec[i]);
            totalWeight  += weights[i];
        }
        double dist = (totalWeight > 0) ? (weightedDist / totalWeight) : 0.0;
        return dist; // ← change this to:
        return 1.0 - dist; // ✅ now 1.0 = maximally opposite = 100% match
    }
}

void MatchEngine::computeMatches(int userId) {
    QVector<double> userVec = getTraitVector(userId);
    QVector<double> weights = loadWeights(userId);
    QString mode = m_db->getMatchMode(userId);

    QList<QVariantMap> profiles = m_db->selectQuery(
        "SELECT u.id as user_id FROM users u "
        "LEFT JOIN profiles p ON p.user_id = u.id "
        "LEFT JOIN traits t ON t.user_id = u.id "
        "WHERE u.id != ?", {userId});

    for (const auto &p : std::as_const(profiles)) {
        int targetId = p.value("user_id").toInt();
        QVector<double> tv = getTraitVector(targetId);
        double score = scoreCandidate(userVec, tv, weights, mode);
        m_db->saveMatchScore(userId, targetId, score);
    }
}

void MatchEngine::refreshMatches(int userId) {
    if (userId <= 0) return;
    m_db->execQuery("DELETE FROM matches WHERE user_id = ?", {userId});
    computeMatches(userId);
    emit matchesRefreshed(userId);
    qDebug() << "Matches refreshed for user" << userId
             << "| mode:" << m_db->getMatchMode(userId);
}

void MatchEngine::refreshMatchesAsync(int userId, const QString &dbPath)
{
    if (userId <= 0) return;

    // Use a plain MatchEngine* — QMetaObject::invokeMethod with
    // Qt::QueuedConnection is safe as long as the object outlives the call,
    // which it does (MatchEngine lives for the entire app lifetime).
    MatchEngine *engine = this;

    QThread *t = new QThread();
    QObject::connect(t, &QThread::started, [engine, userId, dbPath, t]() {
        // Open a completely separate SQLite connection on this thread.
        // WAL mode allows this writer and the main-thread reader to run
        // simultaneously without locking each other.
        Databasemanager bgDb;
        QString connName = QString("match_refresh_%1").arg(userId);
        if (!bgDb.openDatabase(dbPath, connName)) {
            qWarning() << "refreshMatchesAsync: failed to open bg DB";
            t->quit();
            return;
        }

        // Perform all the heavy DB work here, off the main thread.
        bgDb.execQuery("DELETE FROM matches WHERE user_id = ?", {userId});

        QString mode = bgDb.getMatchMode(userId);

        auto getVec = [&](int uid) -> QVector<double> {
            QVariantMap row = bgDb.selectOne(
                "SELECT introvertness,adventurous,career,tech,sports,arts,travel "
                "FROM traits WHERE user_id=?", {uid});
            return { row.value("introvertness",50).toDouble() / 100.0,
                    row.value("adventurous",50).toDouble() / 100.0,
                    row.value("career",50).toDouble() / 100.0,
                    row.value("tech",50).toDouble() / 100.0,
                    row.value("sports",50).toDouble() / 100.0,
                    row.value("arts",50).toDouble() / 100.0,
                    row.value("travel",50).toDouble() / 100.0 };
        };
        auto getWeights = [&](int uid) -> QVector<double> {
            QVariantMap w = bgDb.selectOne(
                "SELECT introvertness,adventurous,career,tech,sports,arts,travel "
                "FROM user_trait_weights WHERE user_id=?", {uid});
            if (w.isEmpty()) return QVector<double>(7, 1.0);
            return { w.value("introvertness",1.0).toDouble(),
                    w.value("adventurous",1.0).toDouble(),
                    w.value("career",1.0).toDouble(),
                    w.value("tech",1.0).toDouble(),
                    w.value("sports",1.0).toDouble(),
                    w.value("arts",1.0).toDouble(),
                    w.value("travel",1.0).toDouble() };
        };

        QVector<double> userVec = getVec(userId);
        QVector<double> weights = getWeights(userId);

        QList<QVariantMap> profiles = bgDb.selectQuery(
            "SELECT u.id as user_id FROM users u "
            "LEFT JOIN profiles p ON p.user_id = u.id "
            "LEFT JOIN traits t ON t.user_id = u.id "
            "WHERE u.id != ?", {userId});

        for (const auto &p : std::as_const(profiles)) {
            int tid = p.value("user_id").toInt();
            QVector<double> tv = getVec(tid);
            double score = 0.0;
            if (mode == "similar") {
                double dot = 0, na = 0, nb = 0;
                for (int i = 0; i < 7; ++i) {
                    double a = userVec[i] * weights[i];
                    double b = tv[i]      * weights[i];
                    dot += a*b; na += a*a; nb += b*b;
                }
                score = (na > 0 && nb > 0) ? dot / (qSqrt(na) * qSqrt(nb)) : 0.0;
            } else {
                double wDist = 0, wTot = 0;
                for (int i = 0; i < 7; ++i) {
                    wDist += weights[i] * qAbs(userVec[i] - tv[i]);
                    wTot  += weights[i];
                }
                double dist = (wTot > 0) ? wDist / wTot : 0.0;
                score = 1.0 - dist;
            }
            bgDb.saveMatchScore(userId, tid, score);
        }

        qDebug() << "refreshMatchesAsync: done for user" << userId;

        // Post matchesRefreshed back to the main thread.
        // We use the string-based invoke (no lambda) to avoid capture issues.
        QMetaObject::invokeMethod(engine, "matchesRefreshed",
                                  Qt::QueuedConnection,
                                  Q_ARG(int, userId));
        t->quit();
    });
    QObject::connect(t, &QThread::finished, t, &QThread::deleteLater);
    t->start();
}

QVariantList MatchEngine::getRankedMatches(int userId, int limit) {
    QVariantList result;
    for (const auto &row : m_db->getRankedMatches(userId, limit))
        result << QVariant(row);
    return result;
}

void MatchEngine::recordInteraction(int actorId, int targetId, const QString &action) {
    m_db->recordInteraction(actorId, targetId, action);

    if (action == "like") {
        QSqlQuery check(m_db->db());
        check.prepare(
            "SELECT action FROM interactions "
            "WHERE actor_id = ? AND target_id = ? AND action = 'like'");
        check.addBindValue(targetId);
        check.addBindValue(actorId);
        if (check.exec() && check.next()) {
            emit mutualMatchDetected(actorId, targetId);
        }
    }

    if (action == "like" || action == "decline") {
        updateAdaptiveWeights(actorId);
    }

    // FIX: Removed blocking refreshMatches(actorId) call from here.
    // It was doing 15+ synchronous DB queries on the UI thread every time
    // the user swiped, causing the "Not Responding" freeze.
    // refreshMatches is still called on login (deferred 500ms in main.cpp)
    // and on startup (deferred 1500ms in main.cpp), so match scores stay fresh.
}

double MatchEngine::calculateMatchScore(int userId, int targetId) {
    QVector<double> userVec = getTraitVector(userId);
    QVector<double> tv      = getTraitVector(targetId);
    QVector<double> weights = loadWeights(userId);
    QString mode = m_db->getMatchMode(userId);
    return scoreCandidate(userVec, tv, weights, mode);
}
