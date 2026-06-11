/****************************************************************************
** Meta object code from reading C++ file 'ProfileManager.h'
**
** Created by: The Qt Meta Object Compiler version 69 (Qt 6.11.0)
**
** WARNING! All changes made in this file will be lost!
*****************************************************************************/

#include "../../../../ProfileManager.h"
#include <QtCore/qmetatype.h>

#include <QtCore/qtmochelpers.h>

#include <memory>


#include <QtCore/qxptype_traits.h>
#if !defined(Q_MOC_OUTPUT_REVISION)
#error "The header file 'ProfileManager.h' doesn't include <QObject>."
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
struct qt_meta_tag_ZN14ProfileManagerE_t {};
} // unnamed namespace

template <> constexpr inline auto ProfileManager::qt_create_metaobjectdata<qt_meta_tag_ZN14ProfileManagerE_t>()
{
    namespace QMC = QtMocConstants;
    QtMocHelpers::StringRefStorage qt_stringData {
        "ProfileManager",
        "getFollowingCount",
        "",
        "userId",
        "getFollowersCount",
        "getMemberSince",
        "getFollowingList",
        "QVariantList",
        "getFollowersList",
        "verifyAdminPin",
        "input",
        "sendAdminMessage",
        "adminId",
        "toUserId",
        "subject",
        "body",
        "getAdminMessages",
        "markAdminMessageRead",
        "messageId",
        "getUnreadAdminMessages",
        "getAllUsersForAdmin",
        "updateLocation",
        "lat",
        "lng",
        "getDistanceKm",
        "lat1",
        "lng1",
        "lat2",
        "lng2",
        "blockUser",
        "blockerId",
        "blockedId",
        "unblockUser",
        "isBlocked",
        "reportUser",
        "reporterId",
        "reportedId",
        "reason",
        "details",
        "getReports",
        "limit",
        "updateReportStatus",
        "reportId",
        "status",
        "isAdmin",
        "getTotalUsers",
        "getTotalReports",
        "getTotalBlocks",
        "getAvailabilityStatus",
        "setAvailabilityStatus",
        "getCommStyle",
        "setCommStyle",
        "style",
        "getNotLookingFor",
        "setNotLookingFor",
        "text",
        "saveProfile",
        "QVariantMap",
        "profileData",
        "saveTraits",
        "traitData",
        "getProfile",
        "getTraits",
        "setMatchMode",
        "mode",
        "getMatchMode"
    };

    QtMocHelpers::UintData qt_methods {
        // Method 'getFollowingCount'
        QtMocHelpers::MethodData<int(int)>(1, 2, QMC::AccessPublic, QMetaType::Int, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'getFollowersCount'
        QtMocHelpers::MethodData<int(int)>(4, 2, QMC::AccessPublic, QMetaType::Int, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'getMemberSince'
        QtMocHelpers::MethodData<QString(int)>(5, 2, QMC::AccessPublic, QMetaType::QString, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'getFollowingList'
        QtMocHelpers::MethodData<QVariantList(int)>(6, 2, QMC::AccessPublic, 0x80000000 | 7, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'getFollowersList'
        QtMocHelpers::MethodData<QVariantList(int)>(8, 2, QMC::AccessPublic, 0x80000000 | 7, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'verifyAdminPin'
        QtMocHelpers::MethodData<bool(const QString &)>(9, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::QString, 10 },
        }}),
        // Method 'sendAdminMessage'
        QtMocHelpers::MethodData<bool(int, int, const QString &, const QString &)>(11, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 12 }, { QMetaType::Int, 13 }, { QMetaType::QString, 14 }, { QMetaType::QString, 15 },
        }}),
        // Method 'getAdminMessages'
        QtMocHelpers::MethodData<QVariantList(int)>(16, 2, QMC::AccessPublic, 0x80000000 | 7, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'markAdminMessageRead'
        QtMocHelpers::MethodData<bool(int)>(17, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 18 },
        }}),
        // Method 'getUnreadAdminMessages'
        QtMocHelpers::MethodData<int(int)>(19, 2, QMC::AccessPublic, QMetaType::Int, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'getAllUsersForAdmin'
        QtMocHelpers::MethodData<QVariantList()>(20, 2, QMC::AccessPublic, 0x80000000 | 7),
        // Method 'updateLocation'
        QtMocHelpers::MethodData<bool(int, double, double)>(21, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 }, { QMetaType::Double, 22 }, { QMetaType::Double, 23 },
        }}),
        // Method 'getDistanceKm'
        QtMocHelpers::MethodData<double(double, double, double, double)>(24, 2, QMC::AccessPublic, QMetaType::Double, {{
            { QMetaType::Double, 25 }, { QMetaType::Double, 26 }, { QMetaType::Double, 27 }, { QMetaType::Double, 28 },
        }}),
        // Method 'blockUser'
        QtMocHelpers::MethodData<bool(int, int)>(29, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 30 }, { QMetaType::Int, 31 },
        }}),
        // Method 'unblockUser'
        QtMocHelpers::MethodData<bool(int, int)>(32, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 30 }, { QMetaType::Int, 31 },
        }}),
        // Method 'isBlocked'
        QtMocHelpers::MethodData<bool(int, int)>(33, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 30 }, { QMetaType::Int, 31 },
        }}),
        // Method 'reportUser'
        QtMocHelpers::MethodData<bool(int, int, const QString &, const QString &)>(34, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 35 }, { QMetaType::Int, 36 }, { QMetaType::QString, 37 }, { QMetaType::QString, 38 },
        }}),
        // Method 'getReports'
        QtMocHelpers::MethodData<QVariantList(int)>(39, 2, QMC::AccessPublic, 0x80000000 | 7, {{
            { QMetaType::Int, 40 },
        }}),
        // Method 'getReports'
        QtMocHelpers::MethodData<QVariantList()>(39, 2, QMC::AccessPublic | QMC::MethodCloned, 0x80000000 | 7),
        // Method 'updateReportStatus'
        QtMocHelpers::MethodData<bool(int, const QString &)>(41, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 42 }, { QMetaType::QString, 43 },
        }}),
        // Method 'isAdmin'
        QtMocHelpers::MethodData<bool(int)>(44, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'getTotalUsers'
        QtMocHelpers::MethodData<int()>(45, 2, QMC::AccessPublic, QMetaType::Int),
        // Method 'getTotalReports'
        QtMocHelpers::MethodData<int()>(46, 2, QMC::AccessPublic, QMetaType::Int),
        // Method 'getTotalBlocks'
        QtMocHelpers::MethodData<int()>(47, 2, QMC::AccessPublic, QMetaType::Int),
        // Method 'getAvailabilityStatus'
        QtMocHelpers::MethodData<QString(int)>(48, 2, QMC::AccessPublic, QMetaType::QString, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'setAvailabilityStatus'
        QtMocHelpers::MethodData<bool(int, const QString &)>(49, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 }, { QMetaType::QString, 43 },
        }}),
        // Method 'getCommStyle'
        QtMocHelpers::MethodData<QString(int)>(50, 2, QMC::AccessPublic, QMetaType::QString, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'setCommStyle'
        QtMocHelpers::MethodData<bool(int, const QString &)>(51, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 }, { QMetaType::QString, 52 },
        }}),
        // Method 'getNotLookingFor'
        QtMocHelpers::MethodData<QString(int)>(53, 2, QMC::AccessPublic, QMetaType::QString, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'setNotLookingFor'
        QtMocHelpers::MethodData<bool(int, const QString &)>(54, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 }, { QMetaType::QString, 55 },
        }}),
        // Method 'saveProfile'
        QtMocHelpers::MethodData<bool(int, const QVariantMap &)>(56, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 }, { 0x80000000 | 57, 58 },
        }}),
        // Method 'saveTraits'
        QtMocHelpers::MethodData<bool(int, const QVariantMap &)>(59, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 }, { 0x80000000 | 57, 60 },
        }}),
        // Method 'getProfile'
        QtMocHelpers::MethodData<QVariantMap(int)>(61, 2, QMC::AccessPublic, 0x80000000 | 57, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'getTraits'
        QtMocHelpers::MethodData<QVariantMap(int)>(62, 2, QMC::AccessPublic, 0x80000000 | 57, {{
            { QMetaType::Int, 3 },
        }}),
        // Method 'setMatchMode'
        QtMocHelpers::MethodData<bool(int, const QString &)>(63, 2, QMC::AccessPublic, QMetaType::Bool, {{
            { QMetaType::Int, 3 }, { QMetaType::QString, 64 },
        }}),
        // Method 'getMatchMode'
        QtMocHelpers::MethodData<QString(int)>(65, 2, QMC::AccessPublic, QMetaType::QString, {{
            { QMetaType::Int, 3 },
        }}),
    };
    QtMocHelpers::UintData qt_properties {
    };
    QtMocHelpers::UintData qt_enums {
    };
    return QtMocHelpers::metaObjectData<ProfileManager, qt_meta_tag_ZN14ProfileManagerE_t>(QMC::MetaObjectFlag{}, qt_stringData,
            qt_methods, qt_properties, qt_enums);
}
Q_CONSTINIT const QMetaObject ProfileManager::staticMetaObject = { {
    QMetaObject::SuperData::link<QObject::staticMetaObject>(),
    qt_staticMetaObjectStaticContent<qt_meta_tag_ZN14ProfileManagerE_t>.stringdata,
    qt_staticMetaObjectStaticContent<qt_meta_tag_ZN14ProfileManagerE_t>.data,
    qt_static_metacall,
    nullptr,
    qt_staticMetaObjectRelocatingContent<qt_meta_tag_ZN14ProfileManagerE_t>.metaTypes,
    nullptr
} };

void ProfileManager::qt_static_metacall(QObject *_o, QMetaObject::Call _c, int _id, void **_a)
{
    auto *_t = static_cast<ProfileManager *>(_o);
    if (_c == QMetaObject::InvokeMetaMethod) {
        switch (_id) {
        case 0: { int _r = _t->getFollowingCount((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<int*>(_a[0]) = std::move(_r); }  break;
        case 1: { int _r = _t->getFollowersCount((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<int*>(_a[0]) = std::move(_r); }  break;
        case 2: { QString _r = _t->getMemberSince((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QString*>(_a[0]) = std::move(_r); }  break;
        case 3: { QVariantList _r = _t->getFollowingList((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QVariantList*>(_a[0]) = std::move(_r); }  break;
        case 4: { QVariantList _r = _t->getFollowersList((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QVariantList*>(_a[0]) = std::move(_r); }  break;
        case 5: { bool _r = _t->verifyAdminPin((*reinterpret_cast<std::add_pointer_t<QString>>(_a[1])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 6: { bool _r = _t->sendAdminMessage((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[3])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[4])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 7: { QVariantList _r = _t->getAdminMessages((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QVariantList*>(_a[0]) = std::move(_r); }  break;
        case 8: { bool _r = _t->markAdminMessageRead((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 9: { int _r = _t->getUnreadAdminMessages((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<int*>(_a[0]) = std::move(_r); }  break;
        case 10: { QVariantList _r = _t->getAllUsersForAdmin();
            if (_a[0]) *reinterpret_cast<QVariantList*>(_a[0]) = std::move(_r); }  break;
        case 11: { bool _r = _t->updateLocation((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<double>>(_a[2])),(*reinterpret_cast<std::add_pointer_t<double>>(_a[3])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 12: { double _r = _t->getDistanceKm((*reinterpret_cast<std::add_pointer_t<double>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<double>>(_a[2])),(*reinterpret_cast<std::add_pointer_t<double>>(_a[3])),(*reinterpret_cast<std::add_pointer_t<double>>(_a[4])));
            if (_a[0]) *reinterpret_cast<double*>(_a[0]) = std::move(_r); }  break;
        case 13: { bool _r = _t->blockUser((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 14: { bool _r = _t->unblockUser((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 15: { bool _r = _t->isBlocked((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 16: { bool _r = _t->reportUser((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<int>>(_a[2])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[3])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[4])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 17: { QVariantList _r = _t->getReports((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QVariantList*>(_a[0]) = std::move(_r); }  break;
        case 18: { QVariantList _r = _t->getReports();
            if (_a[0]) *reinterpret_cast<QVariantList*>(_a[0]) = std::move(_r); }  break;
        case 19: { bool _r = _t->updateReportStatus((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 20: { bool _r = _t->isAdmin((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 21: { int _r = _t->getTotalUsers();
            if (_a[0]) *reinterpret_cast<int*>(_a[0]) = std::move(_r); }  break;
        case 22: { int _r = _t->getTotalReports();
            if (_a[0]) *reinterpret_cast<int*>(_a[0]) = std::move(_r); }  break;
        case 23: { int _r = _t->getTotalBlocks();
            if (_a[0]) *reinterpret_cast<int*>(_a[0]) = std::move(_r); }  break;
        case 24: { QString _r = _t->getAvailabilityStatus((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QString*>(_a[0]) = std::move(_r); }  break;
        case 25: { bool _r = _t->setAvailabilityStatus((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 26: { QString _r = _t->getCommStyle((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QString*>(_a[0]) = std::move(_r); }  break;
        case 27: { bool _r = _t->setCommStyle((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 28: { QString _r = _t->getNotLookingFor((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QString*>(_a[0]) = std::move(_r); }  break;
        case 29: { bool _r = _t->setNotLookingFor((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 30: { bool _r = _t->saveProfile((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<QVariantMap>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 31: { bool _r = _t->saveTraits((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<QVariantMap>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 32: { QVariantMap _r = _t->getProfile((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QVariantMap*>(_a[0]) = std::move(_r); }  break;
        case 33: { QVariantMap _r = _t->getTraits((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QVariantMap*>(_a[0]) = std::move(_r); }  break;
        case 34: { bool _r = _t->setMatchMode((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])),(*reinterpret_cast<std::add_pointer_t<QString>>(_a[2])));
            if (_a[0]) *reinterpret_cast<bool*>(_a[0]) = std::move(_r); }  break;
        case 35: { QString _r = _t->getMatchMode((*reinterpret_cast<std::add_pointer_t<int>>(_a[1])));
            if (_a[0]) *reinterpret_cast<QString*>(_a[0]) = std::move(_r); }  break;
        default: ;
        }
    }
}

const QMetaObject *ProfileManager::metaObject() const
{
    return QObject::d_ptr->metaObject ? QObject::d_ptr->dynamicMetaObject() : &staticMetaObject;
}

void *ProfileManager::qt_metacast(const char *_clname)
{
    if (!_clname) return nullptr;
    if (!strcmp(_clname, qt_staticMetaObjectStaticContent<qt_meta_tag_ZN14ProfileManagerE_t>.strings))
        return static_cast<void*>(this);
    return QObject::qt_metacast(_clname);
}

int ProfileManager::qt_metacall(QMetaObject::Call _c, int _id, void **_a)
{
    _id = QObject::qt_metacall(_c, _id, _a);
    if (_id < 0)
        return _id;
    if (_c == QMetaObject::InvokeMetaMethod) {
        if (_id < 36)
            qt_static_metacall(this, _c, _id, _a);
        _id -= 36;
    }
    if (_c == QMetaObject::RegisterMethodArgumentMetaType) {
        if (_id < 36)
            *reinterpret_cast<QMetaType *>(_a[0]) = QMetaType();
        _id -= 36;
    }
    return _id;
}
QT_WARNING_POP
