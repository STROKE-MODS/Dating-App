#include "Databasemanager.h"
#include "AuthManager.h"
#include "ProfileManager.h"
#include "MatchEngine.h"
#include "ChatManager.h"
#include "DatabaseWorker.h"
#include "NotificationPoller.h"
#include <QThread>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QSystemTrayIcon>
#include <QIcon>
#include <QDebug>
#include <QCryptographicHash>
#include <QByteArray>
#include <QRandomGenerator>
#include <QPixmap>
#include <QColor>
#include <QTimer>
#include "AnalyticsManager.h"
#include "LoveRouletteManager.h"
#include <iostream>

namespace {

QString generateSalt()
{
    QByteArray saltBytes(16, 0);
    for (int i = 0; i < 16; ++i) {
        saltBytes[i] = char(QRandomGenerator::global()->bounded(256));
    }
    return saltBytes.toHex();
}

QString hashPasswordWithSalt(const QString &password, const QString &salt)
{
    QByteArray passwordData = password.toUtf8() + salt.toUtf8();
    return QCryptographicHash::hash(passwordData, QCryptographicHash::Sha256).toHex();
}

struct DemoUser {
    QString username;
    QString displayName;
    int age;
    QString gender;
    QString city;
    int introvertness;
    int adventurous;
    int career;
    int tech;
    int sports;
    int arts;
    int travel;
    QString matchMode;
};

void seedDemoUsers(Databasemanager &db)
{
    const QList<DemoUser> demoUsers = {
                                       {"arjun_sharma",   "Arjun Sharma",   24, "Male",   "Mumbai",    30, 80, 70, 85, 60, 40, 75, "similar"},
                                       {"priya_patel",    "Priya Patel",    22, "Female", "Delhi",     65, 45, 80, 60, 30, 75, 55, "similar"},
                                       {"rohan_mehta",    "Rohan Mehta",    27, "Male",   "Bangalore", 20, 90, 50, 70, 85, 35, 90, "opposite"},
                                       {"ananya_singh",   "Ananya Singh",   25, "Female", "Pune",      75, 30, 90, 80, 20, 65, 40, "similar"},
                                       {"vikram_nair",    "Vikram Nair",    29, "Male",   "Chennai",   45, 65, 60, 90, 70, 50, 60, "similar"},
                                       {"kavya_reddy",    "Kavya Reddy",    23, "Female", "Hyderabad", 80, 25, 75, 55, 15, 90, 35, "opposite"},
                                       {"aditya_kumar",   "Aditya Kumar",   26, "Male",   "Kolkata",   55, 70, 45, 40, 80, 60, 85, "similar"},
                                       {"sneha_joshi",    "Sneha Joshi",    24, "Female", "Jaipur",    40, 85, 65, 75, 55, 45, 80, "opposite"},
                                       {"rahul_gupta",    "Rahul Gupta",    28, "Male",   "Ahmedabad", 70, 40, 85, 65, 40, 70, 45, "similar"},
                                       {"meera_iyer",     "Meera Iyer",     22, "Female", "Bangalore", 25, 75, 55, 85, 65, 55, 70, "similar"},
                                       {"karan_malhotra", "Karan Malhotra", 30, "Male",   "Mumbai",    60, 55, 95, 50, 45, 80, 50, "opposite"},
                                       {"divya_sharma",   "Divya Sharma",   26, "Female", "Delhi",     85, 20, 70, 45, 25, 95, 30, "similar"},
                                       {"siddharth_rao",  "Siddharth Rao",  25, "Male",   "Pune",      35, 95, 40, 80, 90, 30, 95, "opposite"},
                                       {"ishaan_chopra",  "Ishaan Chopra",  27, "Male",   "Chennai",   50, 60, 80, 70, 50, 60, 65, "similar"},
                                       {"nisha_verma",    "Nisha Verma",    23, "Female", "Hyderabad", 70, 35, 85, 60, 30, 80, 40, "similar"},
                                       };

    for (const DemoUser &u : demoUsers) {
        if (!db.getUserByUsername(u.username).isEmpty()) continue;

        const QString salt = generateSalt();
        const QString passwordHash = hashPasswordWithSalt(QStringLiteral("1234"), salt);

        if (!db.createUser(u.username, passwordHash, salt)) {
            qDebug() << "Failed to create demo user:" << u.username;
            continue;
        }

        const int userId = db.getUserByUsername(u.username).value(QStringLiteral("id")).toInt();
        db.createProfile(userId, u.displayName, u.age, u.gender, QString(), QString(),
                         u.city, 0.0, 0.0, u.matchMode);
        db.createTraits(userId, u.introvertness, u.adventurous, u.career,
                        u.tech, u.sports, u.arts, u.travel);
        db.updateTraitWeights(userId, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0);
        qDebug() << "Seeded demo user:" << u.username;
    }
}

} // namespace

int main(int argc, char *argv[])
{
    QQuickStyle::setStyle("Material");
    QGuiApplication app(argc, argv);
    app.setApplicationName("Smart Match");
    app.setOrganizationName("SmartMatch");

    // 1. Tray icon
    QPixmap px(32, 32);
    px.fill(QColor("#E8375A"));
    QSystemTrayIcon tray;
    tray.setIcon(QIcon(px));
    tray.setToolTip("Smart Match");
    tray.show();

    // 2. Database
    Databasemanager db;
    if (!db.openDatabase("smartmatch.db")) {
        qDebug() << "Failed to open database";
        return -1;
    }
    db.createTables();

    // Default admin user
    if (db.getUserByUsername("admin").isEmpty()) {
        const QString salt = generateSalt();
        const QString passwordHash = hashPasswordWithSalt(QStringLiteral("1234"), salt);
        db.createUser("admin", passwordHash, salt);
        const int adminId = db.getUserByUsername("admin").value(QStringLiteral("id")).toInt();
        db.createProfile(adminId, "Admin User", 25, "other", "Default admin account", QString(),
                         "New York", 0.0, 0.0, "similar");
        db.createTraits(adminId, 50, 50, 50, 50, 50, 50, 50);
        db.updateTraitWeights(adminId, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0);
    }

    seedDemoUsers(db);

    // 3. Backend managers
    QThread workerThread;
    DatabaseWorker dbWorker("smartmatch.db");
    dbWorker.moveToThread(&workerThread);

    QObject::connect(&workerThread, &QThread::started, &dbWorker, &DatabaseWorker::init);
    workerThread.start();

    AuthManager     authManager(&db);
    ProfileManager  profileManager(&db);
    MatchEngine     matchEngine(&db);
    ChatManager     chatManager(&db, &dbWorker);
    AnalyticsManager analyticsManager(&db);
    LoveRouletteManager loveRoulette(&db);

    QObject::connect(&app, &QGuiApplication::aboutToQuit, [&]() {
        workerThread.quit();
        workerThread.wait();
    });

    // FIX: Removed blocking pre-compute loop from here.
    // It was running 16 users × 15 DB queries each = 240 synchronous DB ops
    // before the window even opened, causing the startup freeze.
    // It now runs 1.5s after the event loop starts (see QTimer::singleShot below).

    // 4. Notification poller
    // BUG FIX: NotificationPoller no longer takes a Databasemanager* — it
    // opens its own connection inside its private worker thread so all SQLite
    // reads happen off the UI thread.  Pass only the tray and the db path.
    NotificationPoller notifPoller(&tray, "smartmatch.db");

    // 5. QML engine
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("authManager",      &authManager);
    engine.rootContext()->setContextProperty("profileManager",   &profileManager);
    engine.rootContext()->setContextProperty("matchEngine",      &matchEngine);
    engine.rootContext()->setContextProperty("chatManager",      &chatManager);
    engine.rootContext()->setContextProperty("analyticsManager", &analyticsManager);
    engine.rootContext()->setContextProperty("loveRoulette",     &loveRoulette);
    engine.rootContext()->setContextProperty("notifPoller",      &notifPoller);

    engine.addImportPath("qrc:/");

    const QUrl url(QStringLiteral("qrc:/qml/main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [&engine, url](QObject *obj, const QUrl &objUrl) {
                         if (!obj && url == objUrl) {
                             QCoreApplication::exit(-1);
                             return;
                         }
                         if (obj && url == objUrl) {
                             engine.rootContext()->setContextProperty("appRoot", obj);

                             // The outer StackView in main.qml has objectName "stackView".
                             // It covers the full window and is the correct target for
                             // full-screen pushes like ChatPage. It is created eagerly
                             // (unlike MainShell's inner StackView which is inside a
                             // lazy Component), so findChild works reliably here.
                             QObject *sv = obj->findChild<QObject*>("stackView");
                             if (sv) {
                                 engine.rootContext()->setContextProperty("mainStackView", sv);
                                 qDebug() << "mainStackView exposed successfully";
                             } else {
                                 qWarning() << "stackView not found in root object";
                             }
                         }
                     }, Qt::DirectConnection);

    engine.load(url);

    // NOTE: The startup-time "pre-compute all users" block was removed.
    // Running refreshMatches() for 16+ users on the main thread (even via
    // singleShot) caused 240+ synchronous SQLite ops that blocked the UI
    // and triggered the chat-section freeze.
    // Match scores for the logged-in user are refreshed on login (500 ms
    // deferred, see sessionChanged handler below), which is sufficient.

    // 6. Start polling on login
    QObject::connect(&authManager, &AuthManager::sessionChanged, [&]() {
        if (authManager.loggedIn()) {
            notifPoller.setUserId(authManager.currentUserId());
            notifPoller.start();
            // Run refreshMatches on a background thread with its own
            // DB connection so it NEVER blocks the UI thread.
            const int uid = authManager.currentUserId();
            matchEngine.refreshMatchesAsync(uid, "smartmatch.db");
            qDebug() << "Poller started for user" << authManager.currentUserId();
        } else {
            notifPoller.stop();
            qDebug() << "Poller stopped";
        }
    });

    return app.exec();
}
