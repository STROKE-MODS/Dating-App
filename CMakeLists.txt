cmake_minimum_required(VERSION 3.16)
project(smart_match VERSION 1.0 LANGUAGES CXX)

set(CMAKE_AUTOUIC ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# ── Find Qt (Qt6 preferred, fallback to Qt5) ─────────────────────────────────
find_package(QT NAMES Qt6 Qt5 REQUIRED COMPONENTS Core Widgets Sql Quick Qml)
find_package(Qt${QT_VERSION_MAJOR} REQUIRED COMPONENTS
    Core Widgets Sql Quick Qml QuickControls2 Multimedia Network Gui)
# Optional modules
find_package(Qt${QT_VERSION_MAJOR} OPTIONAL_COMPONENTS Concurrent Charts Positioning)

# ── Source files ──────────────────────────────────────────────────────────────
set(PROJECT_SOURCES
    main.cpp
    Databasemanager.cpp   Databasemanager.h
    AuthManager.cpp       AuthManager.h
    ProfileManager.cpp    ProfileManager.h
    MatchEngine.cpp       MatchEngine.h
    ChatManager.cpp       ChatManager.h
    DatabaseWorker.cpp    DatabaseWorker.h
    NotificationPoller.cpp NotificationPoller.h
    AnalyticsManager.cpp  AnalyticsManager.h
    LoveRouletteManager.cpp LoveRouletteManager.h
)

# Bundle sqlite3 if present
if(EXISTS ${CMAKE_SOURCE_DIR}/sqlite3.c)
    list(APPEND PROJECT_SOURCES sqlite3.c)
endif()

# ── QML files ─────────────────────────────────────────────────────────────────
set(QML_FILES
    qml/SplashScreen.qml
    qml/main.qml
    qml/LoginPage.qml
    qml/RegisterPage.qml
    qml/MainShell.qml
    qml/MatchListPage.qml
    qml/ProfileDetailPage.qml
    qml/ChatRequestsPage.qml
    qml/ChatPage.qml
    qml/MyProfilePage.qml
    qml/SettingsPage.qml
    qml/ToastNotification.qml
    qml/SoundManager.qml
    qml/CommStyleQuiz.qml
    qml/AnalyticsPage.qml
    qml/AdminPage.qml
    qml/InboxPage.qml
    qml/FollowListPage.qml
    qml/TraitQuizPage.qml
    qml/LocationMapPage.qml
)

# ── Create executable ─────────────────────────────────────────────────────────
if(${QT_VERSION_MAJOR} GREATER_EQUAL 6)
    qt_add_executable(smart_match
        MANUAL_FINALIZATION
        ${PROJECT_SOURCES}
        ${QML_FILES}
        resources.qrc
    )
else()
    add_executable(smart_match
        ${PROJECT_SOURCES}
        ${QML_FILES}
        resources.qrc
    )
endif()

# ── Link libraries — single call, PRIVATE keyword only ───────────────────────
set(QT_LIBS
    Qt${QT_VERSION_MAJOR}::Core
    Qt${QT_VERSION_MAJOR}::Gui
    Qt${QT_VERSION_MAJOR}::Widgets
    Qt${QT_VERSION_MAJOR}::Sql
    Qt${QT_VERSION_MAJOR}::Quick
    Qt${QT_VERSION_MAJOR}::Qml
    Qt${QT_VERSION_MAJOR}::QuickControls2
    Qt${QT_VERSION_MAJOR}::Multimedia
    Qt${QT_VERSION_MAJOR}::Network
)

# Optional — only add if found
if(Qt${QT_VERSION_MAJOR}Concurrent_FOUND)
    list(APPEND QT_LIBS Qt${QT_VERSION_MAJOR}::Concurrent)
endif()
if(Qt${QT_VERSION_MAJOR}Charts_FOUND)
    list(APPEND QT_LIBS Qt${QT_VERSION_MAJOR}::Charts)
endif()
if(Qt${QT_VERSION_MAJOR}Positioning_FOUND)
    list(APPEND QT_LIBS Qt${QT_VERSION_MAJOR}::Positioning)
endif()

# ONE target_link_libraries call — fixes "keyword/plain signature" errors
target_link_libraries(smart_match PRIVATE ${QT_LIBS})

# ── Bundle / install settings ─────────────────────────────────────────────────
if(${QT_VERSION_MAJOR} VERSION_LESS 6.1.0)
    set(BUNDLE_ID_OPTION MACOSX_BUNDLE_GUI_IDENTIFIER com.example.smart_match)
endif()

set_target_properties(smart_match PROPERTIES
    ${BUNDLE_ID_OPTION}
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

include(GNUInstallDirs)
install(TARGETS smart_match
    BUNDLE  DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

if(QT_VERSION_MAJOR EQUAL 6)
    qt_finalize_executable(smart_match)
endif()
