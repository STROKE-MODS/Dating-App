/****************************************************************************
** Meta object code from reading C++ file 'ChatManager.h'
**
** Created by: The Qt Meta Object Compiler version 69 (Qt 6.11.0)
**
** WARNING! All changes made in this file will be lost!
*****************************************************************************/

#include "../../../../ChatManager.h"
#include <QtCore/qmetatype.h>

#include <QtCore/qtmochelpers.h>

#include <memory>


#include <QtCore/qxptype_traits.h>
#if !defined(Q_MOC_OUTPUT_REVISION)
#error "The header file 'ChatManager.h' doesn't include <QObject>."
#elif Q_MOC_OUTPUT_REVISION != 69
#error "This file was generated using the moc from 6.11.0. It"
#error "cannot be used with the include files from this version of Qt."
#error "(The moc has changed too much.)"
#endif

#ifndef Q_CONSTINIT
#define Q_CONSTINIT
#endif

QT_WARNING_PUSH
QT_WARNING_DISABLE_DEPRECATED
QT_WARNING_DISABLE_GCC("-Wuseless-cast")
namespace {
struct qt_meta_tag_ZN11ChatManagerE_t {};
} // unnamed namespace

template <> constexpr inline auto ChatManager::qt_create_metaobjectdata<qt_meta_tag_ZN11ChatManagerE_t>()
{
    namespace QMC = QtMocConstants;
    QtMocHelpers::StringRefStorage qt_stringData {
        "ChatManager",
        "chatRequestSent",
        "",
        "requestId",
        "chatRequestAnswered",
        "accepted",
        "newMessage",
        "messagesReady",
        "QVariantList",
        "messages",
        "getUnreadCount",
        "readerId",
        "unfollowUser",
        "fromUserId",
        "toUserId",
        "sendChatRequest",
        "answerRequest",
        "accept",
        "sendMessage",
        "senderId",
        "body",
        "requestMessages",
        "limit",
        "getMessages",
        "getPendingRequests",
        "userId",
        "requestStatus",
        "getChatRequestsForUser",
        "getRequestId",
        "clearMessages",
        "markMessagesAsRead"
    };

    QtMocHelpers::UintData qt_methods {
        // Signal 'chatRequestSent'
        QtMocHelpers::SignalData<void(int)>(1, 2, QMC::AccessPublic, QMetaType::Void, {{
            { QMetaType::Int, 3 },
        }}),
        // Signal 'chatRequestAnswered'
        QtMocHelpers::SignalData<void(int, bool)>(4, 2, QMC::AccessPublic, QMetaType::Void, {{
            { QMetaType::Int, 3 }, { QMetaType::Bool, 5 },
        }}),
        // Signal 'newMessage'
        QtMocHelpers::SignalData<void(int)>(6, 2, QMC::AccessPublic, QMetaType::Void, {{
            { QMetaType::Int, 3 },
        }}),
        // Signal 'messagesReady'
        QtMocHelpers::SignalData<void(int, const QVariantList &)>(7, 2, QMC::AccessPublic, QMetaType::Void, {{
            { QMetaType::Int, 3 }, { 0x80000000 | 8, 9 },
        }}),
        // Method 'getUnreadCount'
        QtMocHelpers::MethodData<int(int, int)>(10, 2, QMC::AccessPublic, QMetaType::Int, {{
            { QMetaType::Int, 3 }, { QMetaType::Int, 11 },
        }}),
        // Method 'unfollowUser'
        QtMocHelpers::MethodData<bool(int, int)>(12, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 13 }, { QMetaType::Int, 14 },
        }}),
        // Method 'sendChatRequest'
        QtMocHelpers::MethodData<int(int, int)>(15, 2, QMC::AccessPublic, QMetaType::Int, {{
            { QMetaType::Int, 13 }, { QMetaType::Int, 14 },
        }}),
        // Method 'answerRequest'
        QtMocHelpers::MethodData<bool(int, bool)>(16, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 }, { QMetaType::Bool, 17 },
        }}),
        // Method 'sendMessage'
        QtMocHelpers::MethodData<bool(int, int, const QString &)>(18, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 }, { QMetaType::Int, 19 }, { QMetaType::QString, 20 },
        }}),
        // Method 'requestMessages'
        QtMocHelpers::MethodData<void(int, int)>(21, 2, QMC::AccessPublic, QMetaType::Void, {{
            { QMetaType::Int, 3 }, { QMetaType::Int, 22 },
        }}),
        // Method 'requestMessages'
        QtMocHelpers::MethodData<void(int)>(21, 2, QMC::AccessPublic | QMC::MethodCloned, QMetaType::Void, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'getMessages'
        QtMocHelpers::MethodData<QVariantList(int, int)>(23, 2, QMC::AccessPublic, 0x80000000 | 8, {{
            { QMetaType::Int, 3 }, { QMetaType::Int, 22 },
        }}),
        // Method 'getMessages'
        QtMocHelpers::MethodData<QVariantList(int)>(23, 2, QMC::AccessPublic | QMC::MethodCloned, 0x80000000 | 8, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'getPendingRequests'
        QtMocHelpers::MethodData<QVariantList(int)>(24, 2, QMC::AccessPublic, 0x80000000 | 8, {{
            { QMetaType::Int, 25 },
        }}),
        // Method 'requestStatus'
        QtMocHelpers::MethodData<QString(int, int)>(26, 2, QMC::AccessPublic, QMetaType::QString, {{
            { QMetaType::Int, 13 }, { QMetaType::Int, 14 },
        }}),
        // Method 'getChatRequestsForUser'
        QtMocHelpers::MethodData<QVariantList(int)>(27, 2, QMC::AccessPublic, 0x80000000 | 8, {{
            { QMetaType::Int, 25 },
        }}),
        // Method 'getRequestId'
        QtMocHelpers::MethodData<int(int, int)>(28, 2, QMC::AccessPublic, QMetaType::Int, {{
            { QMetaType::Int, 13 }, { QMetaType::Int, 14 },
        }}),
        // Method 'clearMessages'
        QtMocHelpers::MethodData<bool(int)>(29, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'markMessagesAsRead'
        QtMocHelpers::MethodData<bool(int, int)>(30, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 }, { QMetaType::Int, 11 },
        }}),
    };
    QtMocHelpers::UintData qt_properties {
    };
    QtMocHelpers::UintData qt_enums {
    };
    return QtMocHelpers::metaObjectData<ChatManager, qt_meta_tag_ZN11ChatManagerE_t>(QMC::MetaObjectFlag{}, qt_stringData,
            qt_methods, qt_properties, qt_enums);
}
Q_CONSTINIT const QMetaObject ChatManager::staticMetaObject = { {
    QMetaObject::SuperData::link<QObject::staticMetaObject>(),
    qt_staticMetaObjectStaticContent<qt_meta_tag_ZN11ChatManagerE_t>.stringdata,
    qt_staticMetaObjectStaticContent<qt_meta_tag_ZN11ChatManagerE_t>.data,
    qt_static_metacall,
    nullptr,
    qt_staticMetaObjectRelocatingContent<qt_meta_tag_ZN11ChatManagerE_t>.metaTypes,
    nullptr
} };

void ChatManager::qt_static_metacall(QObject *_o, QMetaObject::Call _c, int _id, void **_a)
{
    auto *_t = static_cast<ChatManager *>(_o);
    if (_c == QMetaObject::InvokeMetaMethod) {
        switch (_id) {
        case 0: _t->chatRequestSent((*reinterpret_cast<std::add_pointer_t<int>>(_a[1]))); break;
        case 1: _t->chatRequestAnswered((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<bool>>(_a[2]))); break;
        case 2: _t->newMessage((*reinterpret_cast<std::add_pointer_t<int>>(_a[1]))); break;
        case 3: _t->messagesReady((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<QVariantList>>(_a[2]))); break;
        case 4: { int _r = _t->getUnreadCount((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])));
            if (_a[0]) *reinterpret_cast<int*>(_a[0]) = std::move(_r); }  break;
        case 5: { bool _r = _t->unfollowUser((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 6: { int _r = _t->sendChatRequest((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])));
            if (_a[0]) *reinterpret_cast<int*>(_a[0]) = std::move(_r); }  break;
        case 7: { bool _r = _t->answerRequest((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<bool>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 8: { bool _r = _t->sendMessage((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[3])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 9: _t->requestMessages((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2]))); break;
        case 10: _t->requestMessages((*reinterpret_cast<std::add_pointer_t<int>>(_a[1]))); break;
        case 11: { QVariantList _r = _t->getMessages((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])));
            if (_a[0]) *reinterpret_cast<QVariantList*>(_a[0]) = std::move(_r); }  break;
        case 12: { QVariantList _r = _t->getMessages((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QVariantList*>(_a[0]) = std::move(_r); }  break;
        case 13: { QVariantList _r = _t->getPendingRequests((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QVariantList*>(_a[0]) = std::move(_r); }  break;
        case 14: { QString _r = _t->requestStatus((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])));
            if (_a[0]) *reinterpret_cast<QString*>(_a[0]) = std::move(_r); }  break;
        case 15: { QVariantList _r = _t->getChatRequestsForUser((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QVariantList*>(_a[0]) = std::move(_r); }  break;
        case 16: { int _r = _t->getRequestId((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])));
            if (_a[0]) *reinterpret_cast<int*>(_a[0]) = std::move(_r); }  break;
        case 17: { bool _r = _t->clearMessages((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 18: { bool _r = _t->markMessagesAsRead((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        default: ;
        }
    }
    if (_c == QMetaObject::IndexOfMethod) {
        if (QtMocHelpers::indexOfMethod<void (ChatManager::*)(int )>(_a, &ChatManager::chatRequestSent, 0))
            return;
        if (QtMocHelpers::indexOfMethod<void (ChatManager::*)(int , bool )>(_a, &ChatManager::chatRequestAnswered, 1))
            return;
        if (QtMocHelpers::indexOfMethod<void (ChatManager::*)(int )>(_a, &ChatManager::newMessage, 2))
            return;
        if (QtMocHelpers::indexOfMethod<void (ChatManager::*)(int , const QVariantList & )>(_a, &ChatManager::messagesReady, 3))
            return;
    }
}

const QMetaObject *ChatManager::metaObject() const
{
    return QObject::d_ptr->metaObject ? QObject::d_ptr->dynamicMetaObject() : &staticMetaObject;
}

void *ChatManager::qt_metacast(const char *_clname)
{
    if (!_clname) return nullptr;
    if (!strcmp(_clname, qt_staticMetaObjectStaticContent<qt_meta_tag_ZN11ChatManagerE_t>.strings))
        return static_cast<void*>(this);
    return QObject::qt_metacast(_clname);
}

int ChatManager::qt_metacall(QMetaObject::Call _c, int _id, void **_a)
{
    _id = QObject::qt_metacall(_c, _id, _a);
    if (_id < 0)
        return _id;
    if (_c == QMetaObject::InvokeMetaMethod) {
        if (_id < 19)
            qt_static_metacall(this, _c, _id, _a);
        _id -= 19;
    }
    if (_c == QMetaObject::RegisterMethodArgumentMetaType) {
        if (_id < 19)
            *reinterpret_cast<QMetaType *>(_a[0]) = QMetaType();
        _id -= 19;
    }
    return _id;
}

// SIGNAL 0
void ChatManager::chatRequestSent(int _t1)
{
    QMetaObject::activate<void>(this, &staticMetaObject, 0, nullptr, _t1);
}

// SIGNAL 1
void ChatManager::chatRequestAnswered(int _t1, bool _t2)
{
    QMetaObject::activate<void>(this, &staticMetaObject, 1, nullptr, _t1, _t2);
}

// SIGNAL 2
void ChatManager::newMessage(int _t1)
{
    QMetaObject::activate<void>(this, &staticMetaObject, 2, nullptr, _t1);
}

// SIGNAL 3
void ChatManager::messagesReady(int _t1, const QVariantList & _t2)
{
    QMetaObject::activate<void>(this, &staticMetaObject, 3, nullptr, _t1, _t2);
}
QT_WARNING_POP
