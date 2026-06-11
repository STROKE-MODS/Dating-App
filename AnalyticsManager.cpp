#include "AnalyticsManager.h"

AnalyticsManager::AnalyticsManager(Databasemanager *db, QObject *parent)
    : QObject(parent),
    m_db(db)
{
}

QVariantList AnalyticsManager::getTraitWeights(int userId)
{
    QVariantList list;

    QVariantMap row = m_db->selectOne(
        "SELECT introvertness, adventurous, career, tech, sports, arts, travel "
        "FROM user_trait_weights "
        "WHERE user_id = ?",
        {userId}
        );

    QStringList labels = {
        "Introvert",
        "Adventure",
        "Career",
        "Tech",
        "Sports",
        "Arts",
        "Travel"
    };

    QStringList dbKeys = {
        "introvertness",
        "adventurous",
        "career",
        "tech",
        "sports",
        "arts",
        "travel"
    };

    for (int i = 0; i < dbKeys.size(); i++) {

        QVariantMap item;
        item["label"] = labels[i];
        item["value"] = row.value(dbKeys[i], 1.0).toDouble();

        list.append(item);
    }

    return list;
}