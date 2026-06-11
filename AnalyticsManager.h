#ifndef ANALYTICSMANAGER_H
#define ANALYTICSMANAGER_H

#include <QObject>
#include <QVariantList>
#include "Databasemanager.h"

class AnalyticsManager : public QObject
{
    Q_OBJECT

public:
    explicit AnalyticsManager(Databasemanager *db, QObject *parent = nullptr);

    Q_INVOKABLE QVariantList getTraitWeights(int userId);

private:
    Databasemanager *m_db;
};

#endif