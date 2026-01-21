/****************************************************************************
** Meta object code from reading C++ file 'dronebridge.h'
**
** Created by: The Qt Meta Object Compiler version 67 (Qt 5.14.2)
**
** WARNING! All changes made in this file will be lost!
*****************************************************************************/

#include <memory>
#include "../../KunmingUAV_GCS/dronebridge.h"
#include <QtCore/qbytearray.h>
#include <QtCore/qmetatype.h>
#if !defined(Q_MOC_OUTPUT_REVISION)
#error "The header file 'dronebridge.h' doesn't include <QObject>."
#elif Q_MOC_OUTPUT_REVISION != 67
#error "This file was generated using the moc from 5.14.2. It"
#error "cannot be used with the include files from this version of Qt."
#error "(The moc has changed too much.)"
#endif

QT_BEGIN_MOC_NAMESPACE
QT_WARNING_PUSH
QT_WARNING_DISABLE_DEPRECATED
struct qt_meta_stringdata_DroneBridge_t {
    QByteArrayData data[28];
    char stringdata0[347];
};
#define QT_MOC_LITERAL(idx, ofs, len) \
    Q_STATIC_BYTE_ARRAY_DATA_HEADER_INITIALIZER_WITH_OFFSET(len, \
    qptrdiff(offsetof(qt_meta_stringdata_DroneBridge_t, stringdata0) + ofs \
        - idx * sizeof(QByteArrayData)) \
    )
static const qt_meta_stringdata_DroneBridge_t qt_meta_stringdata_DroneBridge = {
    {
QT_MOC_LITERAL(0, 0, 11), // "DroneBridge"
QT_MOC_LITERAL(1, 12, 11), // "dataChanged"
QT_MOC_LITERAL(2, 24, 0), // ""
QT_MOC_LITERAL(3, 25, 15), // "positionChanged"
QT_MOC_LITERAL(4, 41, 17), // "connectionChanged"
QT_MOC_LITERAL(5, 59, 21), // "satelliteCountChanged"
QT_MOC_LITERAL(6, 81, 19), // "batteryLevelChanged"
QT_MOC_LITERAL(7, 101, 11), // "rssiChanged"
QT_MOC_LITERAL(8, 113, 22), // "currentUsernameChanged"
QT_MOC_LITERAL(9, 136, 14), // "simulateFlight"
QT_MOC_LITERAL(10, 151, 18), // "setCurrentUsername"
QT_MOC_LITERAL(11, 170, 4), // "name"
QT_MOC_LITERAL(12, 175, 16), // "toggleConnection"
QT_MOC_LITERAL(13, 192, 14), // "setSimPosition"
QT_MOC_LITERAL(14, 207, 3), // "lat"
QT_MOC_LITERAL(15, 211, 3), // "lon"
QT_MOC_LITERAL(16, 215, 3), // "alt"
QT_MOC_LITERAL(17, 219, 8), // "altitude"
QT_MOC_LITERAL(18, 228, 15), // "horizontalSpeed"
QT_MOC_LITERAL(19, 244, 13), // "verticalSpeed"
QT_MOC_LITERAL(20, 258, 8), // "distance"
QT_MOC_LITERAL(21, 267, 14), // "satelliteCount"
QT_MOC_LITERAL(22, 282, 12), // "batteryLevel"
QT_MOC_LITERAL(23, 295, 4), // "rssi"
QT_MOC_LITERAL(24, 300, 8), // "latitude"
QT_MOC_LITERAL(25, 309, 9), // "longitude"
QT_MOC_LITERAL(26, 319, 11), // "isConnected"
QT_MOC_LITERAL(27, 331, 15) // "currentUsername"

    },
    "DroneBridge\0dataChanged\0\0positionChanged\0"
    "connectionChanged\0satelliteCountChanged\0"
    "batteryLevelChanged\0rssiChanged\0"
    "currentUsernameChanged\0simulateFlight\0"
    "setCurrentUsername\0name\0toggleConnection\0"
    "setSimPosition\0lat\0lon\0alt\0altitude\0"
    "horizontalSpeed\0verticalSpeed\0distance\0"
    "satelliteCount\0batteryLevel\0rssi\0"
    "latitude\0longitude\0isConnected\0"
    "currentUsername"
};
#undef QT_MOC_LITERAL

static const uint qt_meta_data_DroneBridge[] = {

 // content:
       8,       // revision
       0,       // classname
       0,    0, // classinfo
      11,   14, // methods
      11,   88, // properties
       0,    0, // enums/sets
       0,    0, // constructors
       0,       // flags
       7,       // signalCount

 // signals: name, argc, parameters, tag, flags
       1,    0,   69,    2, 0x06 /* Public */,
       3,    0,   70,    2, 0x06 /* Public */,
       4,    0,   71,    2, 0x06 /* Public */,
       5,    0,   72,    2, 0x06 /* Public */,
       6,    0,   73,    2, 0x06 /* Public */,
       7,    0,   74,    2, 0x06 /* Public */,
       8,    0,   75,    2, 0x06 /* Public */,

 // slots: name, argc, parameters, tag, flags
       9,    0,   76,    2, 0x08 /* Private */,

 // methods: name, argc, parameters, tag, flags
      10,    1,   77,    2, 0x02 /* Public */,
      12,    0,   80,    2, 0x02 /* Public */,
      13,    3,   81,    2, 0x02 /* Public */,

 // signals: parameters
    QMetaType::Void,
    QMetaType::Void,
    QMetaType::Void,
    QMetaType::Void,
    QMetaType::Void,
    QMetaType::Void,
    QMetaType::Void,

 // slots: parameters
    QMetaType::Void,

 // methods: parameters
    QMetaType::Void, QMetaType::QString,   11,
    QMetaType::Void,
    QMetaType::Void, QMetaType::Double, QMetaType::Double, QMetaType::Double,   14,   15,   16,

 // properties: name, type, flags
      17, QMetaType::QString, 0x00495001,
      18, QMetaType::Double, 0x00495001,
      19, QMetaType::Double, 0x00495001,
      20, QMetaType::QString, 0x00495001,
      21, QMetaType::Int, 0x00495001,
      22, QMetaType::Int, 0x00495001,
      23, QMetaType::Int, 0x00495001,
      24, QMetaType::Double, 0x00495001,
      25, QMetaType::Double, 0x00495001,
      26, QMetaType::Bool, 0x00495001,
      27, QMetaType::QString, 0x00495103,

 // properties: notify_signal_id
       0,
       0,
       0,
       0,
       3,
       4,
       5,
       1,
       1,
       2,
       6,

       0        // eod
};

void DroneBridge::qt_static_metacall(QObject *_o, QMetaObject::Call _c, int _id, void **_a)
{
    if (_c == QMetaObject::InvokeMetaMethod) {
        auto *_t = static_cast<DroneBridge *>(_o);
        Q_UNUSED(_t)
        switch (_id) {
        case 0: _t->dataChanged(); break;
        case 1: _t->positionChanged(); break;
        case 2: _t->connectionChanged(); break;
        case 3: _t->satelliteCountChanged(); break;
        case 4: _t->batteryLevelChanged(); break;
        case 5: _t->rssiChanged(); break;
        case 6: _t->currentUsernameChanged(); break;
        case 7: _t->simulateFlight(); break;
        case 8: _t->setCurrentUsername((*reinterpret_cast< const QString(*)>(_a[1]))); break;
        case 9: _t->toggleConnection(); break;
        case 10: _t->setSimPosition((*reinterpret_cast< double(*)>(_a[1])),(*reinterpret_cast< double(*)>(_a[2])),(*reinterpret_cast< double(*)>(_a[3]))); break;
        default: ;
        }
    } else if (_c == QMetaObject::IndexOfMethod) {
        int *result = reinterpret_cast<int *>(_a[0]);
        {
            using _t = void (DroneBridge::*)();
            if (*reinterpret_cast<_t *>(_a[1]) == static_cast<_t>(&DroneBridge::dataChanged)) {
                *result = 0;
                return;
            }
        }
        {
            using _t = void (DroneBridge::*)();
            if (*reinterpret_cast<_t *>(_a[1]) == static_cast<_t>(&DroneBridge::positionChanged)) {
                *result = 1;
                return;
            }
        }
        {
            using _t = void (DroneBridge::*)();
            if (*reinterpret_cast<_t *>(_a[1]) == static_cast<_t>(&DroneBridge::connectionChanged)) {
                *result = 2;
                return;
            }
        }
        {
            using _t = void (DroneBridge::*)();
            if (*reinterpret_cast<_t *>(_a[1]) == static_cast<_t>(&DroneBridge::satelliteCountChanged)) {
                *result = 3;
                return;
            }
        }
        {
            using _t = void (DroneBridge::*)();
            if (*reinterpret_cast<_t *>(_a[1]) == static_cast<_t>(&DroneBridge::batteryLevelChanged)) {
                *result = 4;
                return;
            }
        }
        {
            using _t = void (DroneBridge::*)();
            if (*reinterpret_cast<_t *>(_a[1]) == static_cast<_t>(&DroneBridge::rssiChanged)) {
                *result = 5;
                return;
            }
        }
        {
            using _t = void (DroneBridge::*)();
            if (*reinterpret_cast<_t *>(_a[1]) == static_cast<_t>(&DroneBridge::currentUsernameChanged)) {
                *result = 6;
                return;
            }
        }
    }
#ifndef QT_NO_PROPERTIES
    else if (_c == QMetaObject::ReadProperty) {
        auto *_t = static_cast<DroneBridge *>(_o);
        Q_UNUSED(_t)
        void *_v = _a[0];
        switch (_id) {
        case 0: *reinterpret_cast< QString*>(_v) = _t->altitude(); break;
        case 1: *reinterpret_cast< double*>(_v) = _t->horizontalSpeed(); break;
        case 2: *reinterpret_cast< double*>(_v) = _t->verticalSpeed(); break;
        case 3: *reinterpret_cast< QString*>(_v) = _t->distance(); break;
        case 4: *reinterpret_cast< int*>(_v) = _t->satelliteCount(); break;
        case 5: *reinterpret_cast< int*>(_v) = _t->batteryLevel(); break;
        case 6: *reinterpret_cast< int*>(_v) = _t->rssi(); break;
        case 7: *reinterpret_cast< double*>(_v) = _t->latitude(); break;
        case 8: *reinterpret_cast< double*>(_v) = _t->longitude(); break;
        case 9: *reinterpret_cast< bool*>(_v) = _t->isConnected(); break;
        case 10: *reinterpret_cast< QString*>(_v) = _t->currentUsername(); break;
        default: break;
        }
    } else if (_c == QMetaObject::WriteProperty) {
        auto *_t = static_cast<DroneBridge *>(_o);
        Q_UNUSED(_t)
        void *_v = _a[0];
        switch (_id) {
        case 10: _t->setCurrentUsername(*reinterpret_cast< QString*>(_v)); break;
        default: break;
        }
    } else if (_c == QMetaObject::ResetProperty) {
    }
#endif // QT_NO_PROPERTIES
}

QT_INIT_METAOBJECT const QMetaObject DroneBridge::staticMetaObject = { {
    QMetaObject::SuperData::link<QObject::staticMetaObject>(),
    qt_meta_stringdata_DroneBridge.data,
    qt_meta_data_DroneBridge,
    qt_static_metacall,
    nullptr,
    nullptr
} };


const QMetaObject *DroneBridge::metaObject() const
{
    return QObject::d_ptr->metaObject ? QObject::d_ptr->dynamicMetaObject() : &staticMetaObject;
}

void *DroneBridge::qt_metacast(const char *_clname)
{
    if (!_clname) return nullptr;
    if (!strcmp(_clname, qt_meta_stringdata_DroneBridge.stringdata0))
        return static_cast<void*>(this);
    return QObject::qt_metacast(_clname);
}

int DroneBridge::qt_metacall(QMetaObject::Call _c, int _id, void **_a)
{
    _id = QObject::qt_metacall(_c, _id, _a);
    if (_id < 0)
        return _id;
    if (_c == QMetaObject::InvokeMetaMethod) {
        if (_id < 11)
            qt_static_metacall(this, _c, _id, _a);
        _id -= 11;
    } else if (_c == QMetaObject::RegisterMethodArgumentMetaType) {
        if (_id < 11)
            *reinterpret_cast<int*>(_a[0]) = -1;
        _id -= 11;
    }
#ifndef QT_NO_PROPERTIES
    else if (_c == QMetaObject::ReadProperty || _c == QMetaObject::WriteProperty
            || _c == QMetaObject::ResetProperty || _c == QMetaObject::RegisterPropertyMetaType) {
        qt_static_metacall(this, _c, _id, _a);
        _id -= 11;
    } else if (_c == QMetaObject::QueryPropertyDesignable) {
        _id -= 11;
    } else if (_c == QMetaObject::QueryPropertyScriptable) {
        _id -= 11;
    } else if (_c == QMetaObject::QueryPropertyStored) {
        _id -= 11;
    } else if (_c == QMetaObject::QueryPropertyEditable) {
        _id -= 11;
    } else if (_c == QMetaObject::QueryPropertyUser) {
        _id -= 11;
    }
#endif // QT_NO_PROPERTIES
    return _id;
}

// SIGNAL 0
void DroneBridge::dataChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 0, nullptr);
}

// SIGNAL 1
void DroneBridge::positionChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 1, nullptr);
}

// SIGNAL 2
void DroneBridge::connectionChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 2, nullptr);
}

// SIGNAL 3
void DroneBridge::satelliteCountChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 3, nullptr);
}

// SIGNAL 4
void DroneBridge::batteryLevelChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 4, nullptr);
}

// SIGNAL 5
void DroneBridge::rssiChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 5, nullptr);
}

// SIGNAL 6
void DroneBridge::currentUsernameChanged()
{
    QMetaObject::activate(this, &staticMetaObject, 6, nullptr);
}
QT_WARNING_POP
QT_END_MOC_NAMESPACE
