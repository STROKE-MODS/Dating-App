#include "LoveRouletteManager.h"
#include "Databasemanager.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QSettings>
#include <QCoreApplication>
#include <QSqlQuery>
#include <QSqlError>
#include <QUrl>

// ── Groq endpoint & model ─────────────────────────────────────────────────────
// Groq exposes an OpenAI-compatible Chat Completions API.
// Docs: https://console.groq.com/docs/openai
static const char* GROQ_URL   = "https://api.groq.com/openai/v1/chat/completions";
static const char* GROQ_MODEL = "llama-3.3-70b-versatile";   // fast + high quality
// Alternative models: "mixtral-8x7b-32768", "llama3-8b-8192", "gemma2-9b-it"

LoveRouletteManager::LoveRouletteManager(Databasemanager *db, QObject *parent)
    : QObject(parent), m_db(db)
{
    m_network = new QNetworkAccessManager(this);

    // Try multiple locations for smartmatch.conf:
    // 1. Next to the executable
    // 2. Working directory (Qt Creator runs from source dir)
    // 3. Environment variable fallback
    QString apiKey;

    // Check next to executable first
    QString exeDir = QCoreApplication::applicationDirPath();
    QSettings settingsExe(exeDir + "/smartmatch.conf", QSettings::IniFormat);
    apiKey = settingsExe.value("groq_api_key").toString();

    // Fall back to working directory
    if (apiKey.isEmpty()) {
        QSettings settingsCwd("smartmatch.conf", QSettings::IniFormat);
        apiKey = settingsCwd.value("groq_api_key").toString();
    }

    // Fall back to environment variable
    if (apiKey.isEmpty()) {
        apiKey = qEnvironmentVariable("GROQ_API_KEY");
    }

    m_apiKey = apiKey;
}

// ── Build the conversation history string ─────────────────────────────────────
QString LoveRouletteManager::buildPrompt(int requestId, int /*spinnerId*/)
{
    QList<QVariantMap> msgs = m_db->getMessages(requestId, 20);

    QString history;
    for (auto &m : msgs) {
        QString sender = m["sender_id"].toInt() == 0
                             ? "Love Roulette"
                             : m["sender_name"].toString();
        history += sender + ": " + m["body"].toString() + "\n";
    }
    return history;
}

// ── Public slot called from QML ───────────────────────────────────────────────
void LoveRouletteManager::spin(int requestId, int spinnerId, const QString &spinnerName)
{
    Q_UNUSED(spinnerName)
    if (m_apiKey.isEmpty()) {
        emit rouletteFailed(
            "No Groq API key configured.\n"
            "Add   groq_api_key=gsk_...   to smartmatch.conf,\n"
            "or set the GROQ_API_KEY environment variable.\n"
            "Get a free key at https://console.groq.com");
        return;
    }

    // Fetch conversation context
    QList<QVariantMap> msgs = m_db->getMessages(requestId, 20);
    QString history = buildPrompt(requestId, spinnerId);

    QString userContent =
        "Conversation history (" + QString::number(msgs.size()) + " messages):\n" +
        (history.isEmpty()
             ? "(No messages yet — this is a brand new conversation)"
             : history);

    QString systemPrompt =
        "You are Love Roulette, a warm and mischievous AI that helps two people deepen "
        "their connection.\n"
        "You will receive a conversation history between two people on a psychology-first dating app.\n"
        "Your job: generate ONE single question — either an icebreaker (if the conversation "
        "is new or surface-level) or a depth prompt (if they've been talking a while).\n\n"
        "Rules:\n"
        "- If fewer than 10 messages exist: generate an icebreaker that reveals character, not facts.\n"
        "- If 10+ messages exist: generate a depth prompt that challenges comfortable assumptions.\n"
        "- NEVER ask about looks, money, job title, or material possessions.\n"
        "- Questions should be about beliefs, feelings, memories, values, or behaviour under pressure.\n"
        "- Keep it to one sentence. No preamble. No explanation. Just the question.\n\n"
        "Examples of good questions:\n"
        "- \"What's something you used to believe strongly that you've since changed your mind about?\"\n"
        "- \"When was the last time you did something that scared you, and did you regret it?\"\n"
        "- \"What does a genuinely good day look like for you — specifically?\"\n"
        "- \"Is there something you wish people asked you more often?\"";

    callGroqAPI(systemPrompt, userContent, requestId);
}

// ── POST to Groq Chat Completions ─────────────────────────────────────────────
void LoveRouletteManager::callGroqAPI(const QString &systemPrompt,
                                      const QString &userContent,
                                      int requestId)
{
    // Construct URL and request separately to avoid MinGW/Qt6 type deduction issues
    QUrl    groqUrl(QString::fromLatin1(GROQ_URL));
    QNetworkRequest req;
    req.setUrl(groqUrl);
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    req.setRawHeader(QByteArrayLiteral("Authorization"),
                     ("Bearer " + m_apiKey).toUtf8());

    // Build OpenAI-compatible messages array with separate system + user roles
    QJsonArray messages;

    QJsonObject sysMsg;
    sysMsg["role"]    = "system";
    sysMsg["content"] = systemPrompt;
    messages.append(sysMsg);

    QJsonObject userMsg;
    userMsg["role"]    = "user";
    userMsg["content"] = userContent;
    messages.append(userMsg);

    QJsonObject body;
    body["model"]       = GROQ_MODEL;
    body["messages"]    = messages;
    body["max_tokens"]  = 150;
    body["temperature"] = 0.9;   // a little warmth / creativity

    QNetworkReply *reply = m_network->post(req, QJsonDocument(body).toJson());

    connect(reply, &QNetworkReply::finished, this, [this, reply, requestId]() {
        QByteArray    data = reply->readAll();
        QJsonDocument doc  = QJsonDocument::fromJson(data);

        // Groq / OpenAI response shape:
        // { "choices": [ { "message": { "content": "..." } } ] }
        QString question = doc["choices"][0]["message"]["content"]
                               .toString().trimmed();

        if (!question.isEmpty()) {
            // Save the roulette question as a message in the DB.
            // Temporarily disable FK so sender_id=0 (system/roulette) is allowed.
            // FIX: foreign_keys ON is now always called unconditionally after the INSERT
            // so it can never get stuck OFF if the INSERT fails, which was corrupting
            // all subsequent FK-dependent queries and causing crashes.
            m_db->execQuery("PRAGMA foreign_keys = OFF", {});
            m_db->execQuery(
                "INSERT INTO messages (request_id, sender_id, body, message_type, sent_at) "
                "VALUES (?, 0, ?, 'roulette', CURRENT_TIMESTAMP)",
                { requestId, "[ROULETTE] " + question }
                );
            m_db->execQuery("PRAGMA foreign_keys = ON", {});

            emit rouletteMessageReady(requestId, question);
        } else {
            // Surface the raw error for easier debugging
            QString errMsg = doc["error"]["message"].toString();
            emit rouletteFailed(errMsg.isEmpty()
                                    ? "Groq returned an empty response."
                                    : "Groq error: " + errMsg);
        }
        reply->deleteLater();
    });
}
