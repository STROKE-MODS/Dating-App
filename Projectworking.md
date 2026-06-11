# CLAUDE.md — Master Software Document
## Project: Qt Desktop Matchmaking Application
**Stack:** C++17 · Qt5/Qt6 · QML · SQLite3**  
**Document Version:** 1.0  
**Status:** Active Development

---

## 1. PROJECT OVERVIEW

A desktop matchmaking/profile registration application built with Qt (C++ + QML) and SQLite3.
Users register a profile, set personality traits, and are matched with others using one of two
matching modes they choose at registration:

| Mode | Behaviour |
|---|---|
| **Similar Trait Matching** | Cosine distance between your trait vector and others |
| **Opposite Trait Matching** | ML-scored: learns from your like/decline history which opposite traits attract you |

Matched profiles appear as a ranked list. Users can send a chat request; the other party must
accept before a conversation opens.

---

## 2. ARCHITECTURE

```
┌─────────────────────────────────────────────────────┐
│                     QML / Frontend                   │
│  RegisterPage · MatchListPage · ChatPage · Profile   │
└───────────────────┬─────────────────────────────────┘
                    │  Q_INVOKABLE / signals+slots
┌───────────────────▼─────────────────────────────────┐
│                   C++ Backend Layer                  │
│  DatabaseManager · AuthManager · MatchEngine         │
│  ChatManager · NotificationPoller · SessionState     │
└───────────────────┬─────────────────────────────────┘
                    │  Qt SQL (QSqlDatabase / QSqlQuery)
┌───────────────────▼─────────────────────────────────┐
│              SQLite3  (matchapp.db)                  │
│  users · profiles · traits · interactions            │
│  matches · chat_requests · messages · sessions       │
└─────────────────────────────────────────────────────┘
```

### 2.1 Key Design Rules
- **No external ML library.** All scoring is computed in pure C++ using data already in SQLite.
- **No network server required.** Real-time feel is achieved with a `QTimer` polling SQLite every
  2 seconds, plus `QSystemTrayIcon` for OS-level desktop notifications.
- **Single database file** (`matchapp.db`) lives next to the executable.
- Every backend class is registered with `qmlRegisterType` or exposed as a context property so
  QML can call it directly.

---

## 3. DATABASE SCHEMA  (SQLite3)

### 3.1 `users`
```sql
CREATE TABLE IF NOT EXISTS users (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    username      TEXT    NOT NULL UNIQUE,
    password_hash TEXT    NOT NULL,
    salt          TEXT    NOT NULL,
    created_at    DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

### 3.2 `profiles`
```sql
CREATE TABLE IF NOT EXISTS profiles (
    user_id       INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    display_name  TEXT,
    age           INTEGER,
    gender        TEXT,       -- 'male' | 'female' | 'non-binary' | 'other'
    bio           TEXT,
    image_path    TEXT,       -- absolute path to local photo
    city          TEXT,       -- free-text city name entered by user
    latitude      REAL,       -- optional, for distance calc
    longitude     REAL,       -- optional
    match_mode    TEXT NOT NULL DEFAULT 'similar'  -- 'similar' | 'opposite'
);
```

### 3.3 `traits`
```sql
CREATE TABLE IF NOT EXISTS traits (
    user_id       INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    introvertness INTEGER NOT NULL DEFAULT 50,  -- 0–100 slider
    adventurous   INTEGER NOT NULL DEFAULT 50,
    career        INTEGER NOT NULL DEFAULT 50,
    tech          INTEGER NOT NULL DEFAULT 50,
    sports        INTEGER NOT NULL DEFAULT 50,
    arts          INTEGER NOT NULL DEFAULT 50,
    travel        INTEGER NOT NULL DEFAULT 50
);
```
> All trait values are 0–100 integers from UI sliders.

### 3.4 `interactions`  ← Powers the ML Engine
```sql
CREATE TABLE IF NOT EXISTS interactions (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    actor_id      INTEGER NOT NULL REFERENCES users(id),   -- who acted
    target_id     INTEGER NOT NULL REFERENCES users(id),   -- on whom
    action        TEXT    NOT NULL,   -- 'like' | 'decline'
    created_at    DATETIME DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(actor_id, target_id)
);
```

### 3.5 `matches`  ← Pre-computed ranked scores (cache)
```sql
CREATE TABLE IF NOT EXISTS matches (
    user_id       INTEGER NOT NULL REFERENCES users(id),
    match_user_id INTEGER NOT NULL REFERENCES users(id),
    score         REAL    NOT NULL,   -- 0.0–1.0
    computed_at   DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, match_user_id)
);
```
> Scores are recomputed by `MatchEngine::refreshMatches(userId)` after every like/decline.

### 3.6 `sessions`
```sql
CREATE TABLE IF NOT EXISTS sessions (
    token         TEXT    PRIMARY KEY,
    user_id       INTEGER NOT NULL REFERENCES users(id),
    created_at    DATETIME DEFAULT CURRENT_TIMESTAMP,
    expires_at    DATETIME NOT NULL
);
```

### 3.7 `chat_requests`
```sql
CREATE TABLE IF NOT EXISTS chat_requests (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    from_user_id  INTEGER NOT NULL REFERENCES users(id),
    to_user_id    INTEGER NOT NULL REFERENCES users(id),
    status        TEXT    NOT NULL DEFAULT 'pending',  -- 'pending'|'accepted'|'declined'
    created_at    DATETIME DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(from_user_id, to_user_id)
);
```

### 3.8 `messages`
```sql
CREATE TABLE IF NOT EXISTS messages (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    request_id    INTEGER NOT NULL REFERENCES chat_requests(id),
    sender_id     INTEGER NOT NULL REFERENCES users(id),
    body          TEXT    NOT NULL,
    sent_at       DATETIME DEFAULT CURRENT_TIMESTAMP,
    read_at       DATETIME            -- NULL = unread
);
```

---

## 4. BACKEND LAYER — C++ Classes

### 4.1 `DatabaseManager`  (`DatabaseManager.h/.cpp`)

**Responsibilities:** open/close DB, run migrations, provide raw query helpers.

```cpp
class DatabaseManager : public QObject {
    Q_OBJECT
public:
    explicit DatabaseManager(QObject *parent = nullptr);
    bool openDatabase(const QString &path);
    bool createTables();          // runs all CREATE TABLE IF NOT EXISTS
    QSqlDatabase& db();
    bool execQuery(const QString &sql, const QVariantList &bindings = {});
    QList<QVariantMap> selectQuery(const QString &sql, const QVariantList &bindings = {});
};
```

**Rules:**
- Always use **bound parameters** (`?` placeholders). Never concatenate user input into SQL.
- Enable WAL mode on open: `PRAGMA journal_mode=WAL;` — prevents UI freezes during writes.
- Enable foreign keys: `PRAGMA foreign_keys = ON;`

### 4.2 `AuthManager`  (`AuthManager.h/.cpp`)

**Responsibilities:** register, login, session token, logout.

```cpp
class AuthManager : public QObject {
    Q_OBJECT
    Q_PROPERTY(int  currentUserId READ currentUserId NOTIFY sessionChanged)
    Q_PROPERTY(bool loggedIn      READ loggedIn      NOTIFY sessionChanged)
public:
    Q_INVOKABLE bool registerUser(const QString &username, const QString &password);
    Q_INVOKABLE bool login(const QString &username, const QString &password);
    Q_INVOKABLE void logout();
    int  currentUserId() const;
    bool loggedIn() const;
signals:
    void sessionChanged();
    void loginFailed(const QString &reason);
private:
    QString generateSalt();
    QString hashPassword(const QString &password, const QString &salt);  // SHA-256
    QString generateToken();   // 32-byte random hex
    DatabaseManager *m_db;
    int    m_currentUserId = -1;
    QString m_sessionToken;
};
```

**Password flow:**
```
register:  salt = random 16-byte hex
           hash = SHA256( salt + ":" + password )
           INSERT INTO users (username, password_hash, salt)

login:     SELECT salt, password_hash WHERE username = ?
           verify: SHA256( salt + ":" + input ) == stored_hash
           if OK → INSERT INTO sessions (token, user_id, expires_at = now+8h)
                   store token + user_id in memory
```

**Session token:** kept in `QString m_sessionToken` in memory only. Never written to a config
file. On app restart, user must log in again.

### 4.3 `ProfileManager`  (`ProfileManager.h/.cpp`)

**Responsibilities:** CRUD for profiles and traits.

```cpp
class ProfileManager : public QObject {
    Q_OBJECT
public:
    Q_INVOKABLE bool saveProfile(int userId, const QVariantMap &profileData);
    Q_INVOKABLE bool saveTraits(int userId, const QVariantMap &traitData);
    Q_INVOKABLE QVariantMap getProfile(int userId);
    Q_INVOKABLE QVariantMap getTraits(int userId);
    Q_INVOKABLE bool setMatchMode(int userId, const QString &mode); // "similar"|"opposite"
};
```

### 4.4 `MatchEngine`  (`MatchEngine.h/.cpp`)

**Core logic.** Two algorithms, selected per-user by `match_mode`.

#### Algorithm A — Similar Trait Matching (Cosine Similarity)

```
Given user U with trait vector V_u = [introvertness, adventurous, career, tech, sports, arts, travel]
For each candidate C with vector V_c:

    dot   = Σ (V_u[i] × V_c[i])
    mag_u = √(Σ V_u[i]²)
    mag_c = √(Σ V_c[i]²)
    score = dot / (mag_u × mag_c)       // 0.0 – 1.0, higher = more similar
```

#### Algorithm B — Opposite Trait Matching (Interaction-Learned Scoring)

Because the user wants **different** traits, we invert the cosine distance AND adjust weights
based on which trait differences the user has historically **liked** versus **declined**.

```
Step 1 — Base score (inverse similarity):
    raw_distance = 1.0 - cosine_similarity(V_u, V_c)    // higher = more different

Step 2 — Learn trait weights from interaction history:
    For each trait T in [introvertness … travel]:
        liked_diffs    = AVG( |V_u[T] - V_target[T]| ) for all liked targets
        declined_diffs = AVG( |V_u[T] - V_target[T]| ) for all declined targets

        weight[T] = 1.0 + (liked_diffs - declined_diffs) / 100.0
                    // >1 = user likes large difference on this trait
                    // <1 = user is indifferent to difference on this trait

Step 3 — Weighted distance:
    weighted_score = Σ( weight[T] × |V_u[T] - V_c[T]| ) / Σ weights
    score = weighted_score / 100.0    // normalise to 0–1
```

> **Cold start:** When there are <5 interactions, `weight[T] = 1.0` for all traits (uniform).
> The model becomes meaningful after ~10 interactions.

```cpp
class MatchEngine : public QObject {
    Q_OBJECT
public:
    Q_INVOKABLE void refreshMatches(int userId);          // recompute + store in matches table
    Q_INVOKABLE QVariantList getRankedMatches(int userId, int limit = 50);
    Q_INVOKABLE void recordInteraction(int actorId, int targetId, const QString &action);
                                                          // 'like' | 'decline'
private:
    double cosineSimilarity(const QVector<int> &a, const QVector<int> &b);
    QMap<QString, double> learnTraitWeights(int userId);  // Algorithm B Step 2
    DatabaseManager *m_db;
};
```

**When to call `refreshMatches`:**
- After the current user records a like or decline (`recordInteraction` calls it internally).
- On app launch (background thread via `QtConcurrent::run`).

### 4.5 `NotificationPoller`  (`NotificationPoller.h/.cpp`)

**Responsibilities:** poll SQLite every 2 seconds, emit signals for new events, show OS tray
notifications.

```cpp
class NotificationPoller : public QObject {
    Q_OBJECT
public:
    explicit NotificationPoller(int userId, QSystemTrayIcon *tray, QObject *parent = nullptr);
    void start();   // starts QTimer
    void stop();
signals:
    void newChatRequest(int fromUserId, const QString &fromName);
    void chatRequestAnswered(int requestId, bool accepted);
    void newMessage(int requestId, int fromUserId);
private slots:
    void poll();
private:
    QTimer           m_timer;
    QSystemTrayIcon *m_tray;
    int              m_userId;
    QDateTime        m_lastPollTime;
    DatabaseManager *m_db;
};
```

**Poll logic (every 2 s):**
```sql
-- New chat requests directed at current user
SELECT cr.id, cr.from_user_id, p.display_name
FROM   chat_requests cr
JOIN   profiles p ON p.user_id = cr.from_user_id
WHERE  cr.to_user_id = :me
  AND  cr.status     = 'pending'
  AND  cr.created_at > :lastPollTime;

-- New messages in accepted chats
SELECT m.id, m.request_id, m.sender_id, m.body
FROM   messages m
JOIN   chat_requests cr ON cr.id = m.request_id
WHERE  (cr.from_user_id = :me OR cr.to_user_id = :me)
  AND  m.sender_id != :me
  AND  m.sent_at   >  :lastPollTime;
```

OS notification is shown via `QSystemTrayIcon::showMessage(title, body, icon, 4000)`.

### 4.6 `ChatManager`  (`ChatManager.h/.cpp`)

```cpp
class ChatManager : public QObject {
    Q_OBJECT
public:
    Q_INVOKABLE int  sendChatRequest(int fromId, int toId);
    Q_INVOKABLE bool answerRequest(int requestId, bool accept);   // accept / decline
    Q_INVOKABLE bool sendMessage(int requestId, int senderId, const QString &body);
    Q_INVOKABLE QVariantList getMessages(int requestId, int limit = 100);
    Q_INVOKABLE QVariantList getPendingRequests(int toUserId);
    Q_INVOKABLE QString      requestStatus(int fromId, int toId); // 'none'|'pending'|'accepted'|'declined'
};
```

---

## 5. FRONTEND — QML Pages

### 5.1 Page Map
```
main.qml  (StackView root)
├── SplashScreen.qml
├── LoginPage.qml
├── RegisterPage.qml           (multi-step wizard, 4 steps)
│   ├── Step 1 — BasicInfoStep.qml
│   ├── Step 2 — BioStep.qml
│   ├── Step 3 — TraitsStep.qml
│   └── Step 4 — MatchModeStep.qml
├── MainShell.qml              (sidebar nav + content area)
│   ├── MatchListPage.qml
│   ├── ProfileDetailPage.qml
│   ├── ChatRequestsPage.qml
│   └── ChatPage.qml
└── MyProfilePage.qml          (view/edit own profile)
```

### 5.2 Context Properties (registered in `main.cpp`)
```cpp
engine.rootContext()->setContextProperty("authManager",    &authManager);
engine.rootContext()->setContextProperty("profileManager", &profileManager);
engine.rootContext()->setContextProperty("matchEngine",    &matchEngine);
engine.rootContext()->setContextProperty("chatManager",    &chatManager);
engine.rootContext()->setContextProperty("notifPoller",    &notifPoller);
```

### 5.3 Match Score Display Rule
```
score >= 0.80  →  badge "95% Match"  background: #22C55E (green)
score >= 0.60  →  badge "72% Match"  background: #F59E0B (amber)
score >= 0.40  →  badge "55% Match"  background: #F97316 (orange)
score <  0.40  →  not shown in list
```

---

## 5A. DESIGN SYSTEM

### Color Palette
```
Background (app window)      #FAFAFA   -- near-white warm
Surface (cards, panels)      #FFFFFF   -- pure white
Surface secondary            #F3F4F6   -- light gray
Border / divider             #E5E7EB

Primary gradient start       #FF6B6B   -- warm coral-red
Primary gradient end         #FF8E53   -- orange-amber
  → used for buttons, active states, progress bars

Accent (secondary action)    #7C3AED   -- rich violet
Accent light                 #EDE9FE   -- violet tint background

Text primary                 #111827   -- near-black
Text secondary               #6B7280   -- medium gray
Text muted                   #9CA3AF   -- light gray
Text on primary              #FFFFFF

Success                      #22C55E
Warning                      #F59E0B
Error                        #EF4444
```

### Typography  (use system fonts via Qt font family)
```
Font family:   "Segoe UI" (Windows) / "SF Pro Display" (macOS) / "Ubuntu" (Linux)
               → in QML: Qt.platform.os === "windows" ? "Segoe UI" : "SF Pro Display"

Heading 1:     28px  weight 700  color #111827
Heading 2:     22px  weight 600  color #111827
Heading 3:     18px  weight 600  color #111827
Body:          15px  weight 400  color #374151
Body small:    13px  weight 400  color #6B7280
Label:         12px  weight 500  color #6B7280  (ALL CAPS + letter-spacing 0.5px)
Button:        15px  weight 600  color #FFFFFF
```

### Spacing Scale  (use multiples of 4px)
```
xs:   4px   sm:   8px   md:  16px
lg:  24px   xl:  32px   2xl: 48px
```

### Corner Radius
```
Button, input, badge:  8px
Card:                 16px
Profile photo:        50% (circle) for thumbnails,  16px for full-size
Modal / bottom sheet: 20px top corners
```

### Shadows  (QML: layer.effect: DropShadow)
```
Card shadow:    color #00000014  radius 12  offsetY 4
Button shadow:  color #FF6B6B40  radius 8   offsetY 3  (colored glow on primary)
```

### Primary Button Component
```qml
// PrimaryButton.qml
Rectangle {
    width: parent.width;  height: 52
    radius: 8
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: "#FF6B6B" }
        GradientStop { position: 1.0; color: "#FF8E53" }
    }
    // Hover: opacity 0.92 + scale 1.01 (Behavior on scale { SmoothedAnimation })
    // Pressed: opacity 0.85 + scale 0.98
    // Disabled: colors replaced with #D1D5DB, text #9CA3AF
    Text { text: buttonText; color: "white"; font.pixelSize: 15; font.weight: Font.DemiBold
           anchors.centerIn: parent }
}
```

### TextInput Component
```qml
// AppTextField.qml
Column {
    spacing: 6
    Text  { text: label; font.pixelSize: 12; color: "#6B7280"; font.capitalization: Font.AllUppercase }
    Rectangle {
        height: 48;  radius: 8
        color: "#F9FAFB"
        border.color: input.activeFocus ? "#FF6B6B" : "#E5E7EB"
        border.width: input.activeFocus ? 2 : 1
        // Animate border color: Behavior { ColorAnimation { duration: 150 } }
        TextInput { id: input; anchors { fill: parent; margins: 14 }
                    font.pixelSize: 15; color: "#111827" }
    }
}
```

### Color-Coded Trait Slider
```qml
// TraitSlider.qml
Column {
    spacing: 8
    Row {
        Text { text: leftLabel;  color: "#6B7280"; font.pixelSize: 12 }
        Item { Layout.fillWidth: true }
        Text { text: rightLabel; color: "#6B7280"; font.pixelSize: 12 }
    }
    Slider {
        from: 0;  to: 100;  value: 50
        background: Rectangle {
            // Left of handle: gradient #3B82F6 (blue) → #22C55E (green)
            // Right of handle: gradient #F59E0B (amber) → #EF4444 (red)
            // Achieved with two Rectangle items clipped to handle position
            radius: 4;  height: 6
        }
        handle: Rectangle {
            width: 22;  height: 22;  radius: 11
            color: "white"
            border.color: "#FF6B6B";  border.width: 2
            layer.enabled: true
            layer.effect: DropShadow { radius: 4; color: "#00000025" }
        }
    }
    // Live numeric badge next to handle showing current value 0–100
}
```

---

## 5B. PAGE SPECIFICATIONS

### PAGE 1 — `LoginPage.qml`
```
Layout: centered column, max-width 420px, vertically centered in window

┌────────────────────────────────────┐
│                                    │
│   [App logo / heart icon 64px]     │
│   "MatchApp"   H1                  │
│   "Find your person."  Body gray   │
│                         ↕ 40px     │
│   [  Username          ]  TextField│
│                         ↕ 16px     │
│   [  Password    👁  ]  TextField  │
│                         ↕ 24px     │
│   [   Sign In   ————————————— ]   │  PrimaryButton full-width
│                         ↕ 16px     │
│   "Don't have an account?  Sign up"│
│    body-small gray      coral link │
└────────────────────────────────────┘

Error state: red banner above button "Incorrect username or password"
Loading state: button shows spinner, disabled
```

### PAGE 2 — `RegisterPage.qml`  (4-step wizard)

**Progress bar at top:**
```qml
// 4 segments, filled left-to-right as steps complete
// Active segment: gradient fill (#FF6B6B → #FF8E53)
// Inactive: #E5E7EB
// Height: 4px, full width, no radius
```

**Step 1 — Basic Info**
```
┌──────────────────────────────────────────┐
│  ← Back    Step 1 of 4      [●●○○]       │
│                                           │
│  [  Circle photo picker, 96px  ]          │
│  "Tap to add photo"  muted label          │
│                         ↕ 24px            │
│  [ Display name           ]   TextField   │
│  [ Age                    ]   TextField   │
│  [ Gender   ▾ ]  DropDown  (male/female/  │
│                             non-binary/   │
│                             other)        │
│  [ City                   ]   TextField   │
│                                           │
│  [   Continue  ──────────────────── ]    │
└──────────────────────────────────────────┘
```

**Step 2 — Bio**
```
│  [ Bio  TextArea  4 lines             ]   │
│  Character count "0 / 300"  bottom-right  │
```

**Step 3 — Traits**
```
Section header: "Tell us who you are"  H2
Subtitle: "Drag each slider — this helps us find your matches"  Body gray

7 TraitSlider components, each with:
  Left label          →  Right label
  ─────────────────────────────────────
  🏠 Homebody         →  🌍 Adventurous
  🤫 Introvert        →  🗣  Extrovert
  💼 Career-focused   →  🎯 Laid-back
  💻 Tech lover       →  🎨 Creative
  ⚽ Sports active    →  🎮 Casual
  🎭 Arts & culture   →  🎵 Music-first
  🏡 Stay local       →  ✈️  Travel lover

Each slider: value 0–100, default 50 (center)
Color: left side blue (#3B82F6), right side orange (#F97316)
       interpolated through green (#22C55E) at center
```

**Step 4 — Match Mode**
```
Header: "How do you want to match?"

Two large selection cards, side by side (or stacked on narrow window):

┌─────────────────────┐   ┌─────────────────────┐
│  🪞  Similar        │   │  🧲  Opposite        │
│                     │   │                     │
│  "Find someone who  │   │  "Find someone who  │
│   thinks like you"  │   │   balances you out" │
│                     │   │                     │
│  Selected:          │   │  Unselected:        │
│  border #FF6B6B 2px │   │  border #E5E7EB 1px │
│  bg #FFF5F5         │   │  bg #FFFFFF         │
└─────────────────────┘   └─────────────────────┘

[   Create my profile  ──────────────────────── ]
```

---

### PAGE 3 — `MainShell.qml`  (persistent shell after login)

```
Window layout (no OS titlebar chrome preferred — use Qt.FramelessWindowHint):

┌───────────────────────────────────────────────────────┐
│  [≡ app logo]  MatchApp          [🔔 2]  [👤 Me]  [─□×]│  ← custom title bar 48px
├──────────┬────────────────────────────────────────────┤
│          │                                            │
│  💘 Matches                                           │
│  💬 Chats  [●2]    ← notification badge               │
│  👤 My Profile                                        │
│          │          Page content area                 │
│  ────    │                                            │
│  ⚙ Settings                                          │
│  🚪 Logout                                           │
│          │                                            │
└──────────┴────────────────────────────────────────────┘
  Sidebar:                Content:
  width 220px             fill remaining width
  bg #FFFFFF
  border-right #E5E7EB

Active nav item: bg #FFF5F5, left border 3px #FF6B6B, text #FF6B6B
Inactive nav item: text #6B7280, hover bg #F9FAFB
```

---

### PAGE 4 — `MatchListPage.qml`

```
Header row:
  "Your Matches"  H1  +  "23 people"  badge  +  [🔄 Refresh] icon-button right

Search/filter bar:
  [ 🔍 Search by name… ]  TextField  +  [Filter ▾] button

List (ListView, spacing 12px):
Each row = MatchRowCard.qml

┌──────────────────────────────────────────────────────┐
│  [Photo]  Name, Age           [  92%  ]  ← score badge│
│  72×72    City 📍                                     │
│  circle   Bio preview (1 line, elided)                │
│           ★★★ Excellent match    (muted, 12px)        │
└──────────────────────────────────────────────────────┘

Photo: CircleImage 72×72, border 2px white, shadow
Score badge: rounded pill, color from score tier
Tap row → pushes ProfileDetailPage

Empty state (no matches yet):
  [Illustration: two puzzle pieces]
  "No matches yet"  H2
  "Complete your profile to start matching"  Body gray
  [  Complete Profile  ]  PrimaryButton
```

---

### PAGE 5 — `ProfileDetailPage.qml`

```
┌──────────────────────────────────────────────────────┐
│  ←  Back                                  [92% Match]│
│                                                      │
│  [Profile photo — full width, height 280px]          │
│   rounded bottom corners 20px                        │
│                                                      │
│  Name, Age                     City 📍               │
│  ──────────────────────────────────────              │
│  Bio text  (expandable "Read more")                  │
│                                                      │
│  "Personality"   section header                      │
│  7 read-only trait bars (filled rectangles 0–100%)   │
│  Color: same blue↔orange gradient as sliders         │
│  Labels shown left (trait name) + right (value/100)  │
│                                                      │
│  ────────────────────────────────────────            │
│                                                      │
│  [  💬 Send Chat Request  ──────────────── ]         │
│  (disabled + "Request Sent" if already sent)         │
│  (disabled + "Chat Active" if already accepted)      │
└──────────────────────────────────────────────────────┘
```

---

### PAGE 6 — `ChatRequestsPage.qml`

```
Header: "Chat Requests"  H1  +  count badge

ListView of pending requests:

┌─────────────────────────────────────────────────────┐
│  [Photo]  Name wants to chat with you               │
│  circle   "2 minutes ago"  muted small              │
│           [ ✓ Accept ]   [ ✗ Decline ]              │
│           green btn      red outline btn             │
└─────────────────────────────────────────────────────┘

Accept  → row animates out (slide right) → opens ChatPage
Decline → row animates out (slide left) → removed from list

Empty state:
  "No pending requests"  centered, muted
```

---

### PAGE 7 — `ChatPage.qml`

```
┌──────────────────────────────────────────────────────┐
│  ←  [Photo]  Name                         ⋮ options  │  ← header 64px
├──────────────────────────────────────────────────────┤
│                                                      │
│            "Today"  ── date separator ──             │
│                                                      │
│        [  Hey! Thanks for connecting 😊  ]  ← them  │
│          bg #F3F4F6  radius 18 18 4 18               │
│          max-width 70%  right-aligned to their side  │
│                                                 14:23│
│                                                      │
│  [ Hi! Really liked your profile  ]  ← me           │
│    bg gradient (#FF6B6B→#FF8E53)                     │
│    text white  radius 18 18 18 4                     │
│    14:24                                             │
│                                                      │
├──────────────────────────────────────────────────────┤
│  [ 📎 ]  [ Type a message…          ]  [ → Send ]   │  ← input bar 64px
│           TextInput grows up to 4 lines              │
└──────────────────────────────────────────────────────┘

Message bubbles:
  Theirs: bg #F3F4F6, text #111827, left-aligned
  Mine:   bg gradient coral→orange, text white, right-aligned
  Timestamp: 11px muted, shown under each bubble

Unread messages: thin coral left-border accent on theirs until read
```

---

### NAVIGATION FLOW
```
App start
    │
    ├─ No session ──► LoginPage
    │                    │  login OK
    │                    ▼
    │               MainShell (persists)
    │                    │
    │         ┌──────────┼──────────┐
    │         ▼          ▼          ▼
    │    MatchList  ChatRequests  MyProfile
    │         │
    │         ▼  (tap row)
    │    ProfileDetail
    │         │
    │         ▼  (Send Chat Request)
    │    ChatRequests (other user)
    │         │  (Accept)
    │         ▼
    │      ChatPage
    │
    └─ Has valid session ──► MainShell (skip login)
```

### NOTIFICATION BANNER  (in-app)
When `notifPoller` emits a signal, show a slide-down toast inside the app window:
```qml
// ToastNotification.qml
Rectangle {
    // Slides down from top of MainShell, z: 999
    // bg white, border-left 4px #FF6B6B, shadow, radius 8
    // Auto-dismiss after 4 seconds
    // Tap → navigates to relevant page (chat request / chat)
    Row {
        [Photo 36px circle]  [Name: message preview]  [→]
    }
}
```

---

## 6. AUTHENTICATION DESIGN  (Recommended)

Since this was not yet designed, implement the following simple stateless session:

1. On successful login, generate a 32-char random hex token.
2. Store in `sessions` table with `expires_at = CURRENT_TIMESTAMP + 8 hours`.
3. Keep token in `AuthManager::m_sessionToken` (memory only).
4. Every `Q_INVOKABLE` that needs auth checks `m_currentUserId != -1`.
5. On app close, delete the session row from DB (`DELETE FROM sessions WHERE token = ?`).
6. No persistent "remember me" in v1 — user logs in fresh each session.

---

## 7. LOCATION / DISTANCE FEATURE

- At registration, user types their **city name** (free text, stored in `profiles.city`).
- Optionally, `profiles.latitude` and `profiles.longitude` can be stored if the user grants
  location access via `QGeoPositionInfoSource` (Qt Positioning module).
- Distance shown on match card = `haversine(lat1, lon1, lat2, lon2)` in km, computed in C++.
- If coordinates unavailable, display city name only.

```cpp
double haversine(double lat1, double lon1, double lat2, double lon2);
// Standard formula, returns distance in km
```

---

## 8. CMakeLists.txt  (Required Modules)

```cmake
cmake_minimum_required(VERSION 3.16)
project(MatchApp VERSION 1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS
    Core Widgets Sql Quick Qml Positioning Concurrent)
# Fallback: find_package(Qt5 ...) with same components

qt_add_executable(MatchApp
    main.cpp
    DatabaseManager.cpp  DatabaseManager.h
    AuthManager.cpp      AuthManager.h
    ProfileManager.cpp   ProfileManager.h
    MatchEngine.cpp      MatchEngine.h
    ChatManager.cpp      ChatManager.h
    NotificationPoller.cpp NotificationPoller.h
)

target_link_libraries(MatchApp PRIVATE
    Qt::Core Qt::Widgets Qt::Sql
    Qt::Quick Qt::Qml Qt::Positioning Qt::Concurrent)

qt_add_qml_module(MatchApp
    URI MatchApp
    VERSION 1.0
    QML_FILES
        qml/main.qml
        qml/LoginPage.qml
        qml/RegisterPage.qml
        qml/MatchListPage.qml
        qml/ProfileDetailPage.qml
        qml/ChatRequestsPage.qml
        qml/ChatPage.qml
)
```

---

## 9. `main.cpp` Boot Sequence

```cpp
int main(int argc, char *argv[]) {
    QApplication app(argc, argv);

    // 1. Database
    DatabaseManager db;
    db.openDatabase("matchapp.db");
    db.createTables();

    // 2. Backend managers
    AuthManager    authManager(&db);
    ProfileManager profileManager(&db);
    MatchEngine    matchEngine(&db);
    ChatManager    chatManager(&db);

    // 3. System tray
    QSystemTrayIcon tray;
    tray.setIcon(QIcon(":/icons/app.png"));
    tray.show();

    // 4. Notification poller (starts after login via signal)
    NotificationPoller notifPoller(-1, &tray);   // userId set after login

    // 5. QML engine
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("authManager",    &authManager);
    engine.rootContext()->setContextProperty("profileManager", &profileManager);
    engine.rootContext()->setContextProperty("matchEngine",    &matchEngine);
    engine.rootContext()->setContextProperty("chatManager",    &chatManager);
    engine.rootContext()->setContextProperty("notifPoller",    &notifPoller);
    engine.load(QUrl(QStringLiteral("qrc:/qml/main.qml")));

    // 6. Start polling when user logs in
    QObject::connect(&authManager, &AuthManager::sessionChanged, [&](){
        if (authManager.loggedIn()) {
            notifPoller.setUserId(authManager.currentUserId());
            notifPoller.start();
            matchEngine.refreshMatches(authManager.currentUserId());
        } else {
            notifPoller.stop();
        }
    });

    return app.exec();
}
```

---

## 10. DATA FLOW — Full User Journey

```
[Register] ─► AuthManager::registerUser()
               ├─ INSERT users (hash+salt)
               ├─ INSERT profiles
               └─ INSERT traits

[Login]    ─► AuthManager::login()
               ├─ verify hash
               ├─ INSERT sessions
               ├─ emit sessionChanged()
               └─ MatchEngine::refreshMatches() ← background thread

[View Matches] ─► MatchEngine::getRankedMatches()
                    └─ SELECT matches WHERE user_id = me ORDER BY score DESC

[Like/Decline] ─► MatchEngine::recordInteraction(me, target, action)
                    ├─ INSERT interactions
                    └─ refreshMatches() ← recomputes all scores for "me"

[Send Chat Req] ─► ChatManager::sendChatRequest(from, to)
                    └─ INSERT chat_requests (status='pending')

[Other user polls] ─► NotificationPoller::poll()
                        ├─ detects new pending request
                        ├─ QSystemTrayIcon::showMessage(...)
                        └─ emit newChatRequest(fromId, name)

[Accept/Decline Chat] ─► ChatManager::answerRequest(requestId, accept)
                           └─ UPDATE chat_requests SET status = ?

[Send Message] ─► ChatManager::sendMessage(requestId, senderId, body)
                    └─ INSERT messages

[Receive Message poll] ─► NotificationPoller::poll()
                             ├─ detects new message
                             └─ emit newMessage(requestId, fromId)
```

---

## 11. SECURITY RULES

| Rule | Implementation |
|---|---|
| No raw SQL from user input | Always use `?` bound parameters in `QSqlQuery` |
| Passwords never stored plain | SHA-256 with per-user random salt |
| Session expires | 8 hours, checked on every protected call |
| Image paths validated | Only allow extensions: `.jpg .jpeg .png .webp` |
| No network exposure | SQLite is local-only; no open ports |

---

## 12. FILE / FOLDER STRUCTURE

```
MatchApp/
├── CMakeLists.txt
├── main.cpp
├── DatabaseManager.h / .cpp
├── AuthManager.h / .cpp
├── ProfileManager.h / .cpp
├── MatchEngine.h / .cpp
├── ChatManager.h / .cpp
├── NotificationPoller.h / .cpp
├── qml/
│   ├── main.qml
│   ├── LoginPage.qml
│   ├── RegisterPage.qml
│   ├── MatchListPage.qml
│   ├── ProfileDetailPage.qml
│   ├── ChatRequestsPage.qml
│   └── ChatPage.qml
├── resources/
│   └── icons/
│       └── app.png
└── matchapp.db              ← created at runtime
```

---

## 13. WHAT IS ALREADY BUILT (baseline)

| Component | Status |
|---|---|
| `CMakeLists.txt` | ✅ Complete (needs Positioning + Concurrent added) |
| `main.cpp` — boot sequence | ✅ Partial (needs notification poller + session wiring) |
| `DatabaseManager` — open + tables | ✅ Partial (needs `interactions`, `matches`, `sessions`, `chat_requests`, `messages` tables) |
| `AuthManager` — register + hash | ✅ Partial (needs login, session token, logout) |
| `main.qml` — registration UI | ✅ Partial |
| `MatchEngine` | ❌ Not started |
| `ProfileManager` | ❌ Not started |
| `ChatManager` | ❌ Not started |
| `NotificationPoller` | ❌ Not started |
| Login / Match / Chat QML pages | ❌ Not started |

---

## 14. IMPLEMENTATION ORDER FOR CLAUDE CODE

Work in this order to avoid dependency issues:

1. **Extend `DatabaseManager`** — add missing tables (Section 3.4–3.8).
2. **Complete `AuthManager`** — login, token, session expiry, logout.
3. **Build `ProfileManager`** — save/load profiles + traits + match_mode.
4. **Build `MatchEngine`** — Algorithm A first, then Algorithm B with trait weights.
5. **Build `ChatManager`** — requests, accept/decline, messages.
6. **Build `NotificationPoller`** — QTimer + tray + SQL polling queries.
7. **Wire `main.cpp`** — connect session signals, start poller.
8. **QML pages** — Login → MatchList → ProfileDetail → ChatRequests → Chat.
9. **Location** — add `QGeoPositionInfoSource`, haversine, distance on match card.

---

*End of CLAUDE.md*