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
    QByteArrayData data[24];
    char stringdata0[284];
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
QT_MOC_LITERAL(8, 113, 14), // "simulateFlight"
QT_MOC_LITERAL(9, 128, 16), // "toggleConnection"
QT_MOC_LITERAL(10, 145, 14), // "setSimPosition"
QT_MOC_LITERAL(11, 160, 3), // "lat"
QT_MOC_LITERAL(12, 164, 3), // "lon"
QT_MOC_LITERAL(13, 168, 3), // "alt"
QT_MOC_LITERAL(14, 172, 8), // "altitude"
QT_MOC_LITERAL(15, 181, 15), // "horizontalSpeed"
QT_MOC_LITERAL(16, 197, 13), // "verticalSpeed"
QT_MOC_LITERAL(17, 211, 8), // "distance"
QT_MOC_LITERAL(18, 220, 14), // "satelliteCount"
QT_MOC_LITERAL(19, 235, 12), // "batteryLevel"
QT_MOC_LITERAL(20, 248, 4), // "rssi"
QT_MOC_LITERAL(21, 253, 8), // "latitude"
QT_MOC_LITERAL(22, 262, 9), // "longitude"
QT_MOC_LITERAL(23, 272, 11) // "isConnected"

    },
    "DroneBridge\0dataChanged\0\0positionChanged\0"
    "connectionChanged\0satelliteCountChanged\0"
    "batteryLevelChanged\0rssiChanged\0"
    "simulateFlight\0toggleConnection\0"
    "setSimPosition\0lat\0lon\0alt\0altitude\0"
    "horizontalSpeed\0verticalSpeed\0distance\0"
    "satelliteCount\0batteryLevel\0rssi\0"
    "latitude\0longitude\0isConnected"
};
#undef QT_MOC_LITERAL

static const uint qt_meta_data_DroneBridge[] = {

 // content:
       8,       // revision
       0,       // classname
       0,    0, // classinfo
       9,   14, // methods
      10,   74, // properties
       0,    0, // enums/sets
       0,    0, // constructors
       0,       // flags
       6,       // signalCount

 // signals: name, argc, parameters, tag, flags
       1,    0,   59,    2, 0x06 /* Public */,
       3,    0,   60,    2, 0x06 /* Public */,
       4,    0,   61,    2, 0x06 /* Public */,
       5,    0,   62,    2, 0x06 /* Public */,
       6,    0,   63,    2, 0x06 /* Public */,
       7,    0,   64,    2, 0x06 /* Public */,

 // slots: name, argc, parameters, tag, flags
       8,    0,   65,    2, 0x08 /* Private */,

 // methods: name, argc, parameters, tag, flags
       9,    0,   66,    2, 0x02 /* Public */,
      10,    3,   67,    2, 0x02 /* Public */,

 // signals: parameters
    QMetaType::Void,
    QMetaType::Void,
    QMetaType::Void,
    QMetaType::Void,
    QMetaType::Void,
    QMetaType::Void,

 // slots: parameters
    QMetaType::Void,

 // methods: parameters
    QMetaType::Void,
    QMetaType::Void, QMetaType::Double, QMetaType::Double, QMetaType::Double,   11,   12,   13,

 // properties: name, type, flags
      14, QMetaType::QString, 0x00495001,
      15, QMetaType::Double, 0x00495001,
      16, QMetaType::Double, 0x00495001,
      17, QMetaType::QString, 0x00495001,
      18, QMetaType::Int, 0x00495001,
      19, QMetaType::Int, 0x00495001,
      20, QMetaType::Int, 0x00495001,
      21, QMetaType::Double, 0x00495001,
      22, QMetaType::Double, 0x00495001,
      23, QMetaType::Bool, 0x00495001,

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
        case 6: _t->simulateFlight(); break;
        case 7: _t->toggleConnection(); break;
        case 8: _t->setSimPosition((*reinterpret_cast< double(*)>(_a[1])),(*reinterpret_cast< double(*)>(_a[2])),(*reinterpret_cast< double(*)>(_a[3]))); break;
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
        default: break;
        }
    } else if (_c == QMetaObject::WriteProperty) {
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
        if (_id < 9)
            qt_static_metacall(this, _c, _id, _a);
        _id -= 9;
    } else if (_c == QMetaObject::RegisterMethodArgumentMetaType) {
        if (_id < 9)
            *reinterpret_cast<int*>(_a[0]) = -1;
        _id -= 9;
    }
#ifndef QT_NO_PROPERTIES
    else if (_c == QMetaObject::ReadProperty || _c == QMetaObject::WriteProperty
            || _c == QMetaObject::ResetProperty || _c == QMetaObject::RegisterPropertyMetaType) {
        qt_static_metacall(this, _c, _id, _a);
        _id -= 10;
    } else if (_c == QMetaObject::QueryPropertyDesignable) {
        _id -= 10;
    } else if (_c == QMetaObject::QueryPropertyScriptable) {
        _id -= 10;
    } else if (_c == QMetaObject::QueryPropertyStored) {
        _id -= 10;
    } else if (_c == QMetaObject::QueryPropertyEditable) {
        _id -= 10;
    } else if (_c == QMetaObject::QueryPropertyUser) {
        _id -= 10;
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
QT_WARNING_POP
QT_END_MOC_NAMESPACE
