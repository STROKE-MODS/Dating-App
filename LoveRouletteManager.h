#pragma once
#include <QObject>
#include <QString>
#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QUrl>

class Databasemanager;

class LoveRouletteManager : public QObject {
    Q_OBJECT
public:
    explicit LoveRouletteManager(Databasemanager *db, QObject *parent = nullptr);

    Q_INVOKABLE void spin(int requestId, int spinnerId, const QString &spinnerName);


signals:
    void rouletteMessageReady(int requestId, const QString &question);
    void rouletteFailed(const QString &reason);

private:
    Databasemanager       *m_db;
    QNetworkAccessManager *m_network;
    QString                m_apiKey;

    QString buildPrompt(int requestId, int spinnerId);
    void    callGroqAPI(const QString &systemPrompt, const QString &userContent, int requestId);
};
