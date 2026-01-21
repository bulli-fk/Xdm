#ifndef DRONEBRIDGE_H
#define DRONEBRIDGE_H

#include <QObject>
#include <QTimer>
#include <QtMath>

class DroneBridge : public QObject
{
    Q_OBJECT

    // 原有属性
    Q_PROPERTY(QString altitude READ altitude NOTIFY dataChanged)
    Q_PROPERTY(double horizontalSpeed READ horizontalSpeed NOTIFY dataChanged)
    Q_PROPERTY(double verticalSpeed READ verticalSpeed NOTIFY dataChanged)
    Q_PROPERTY(QString distance READ distance NOTIFY dataChanged)
    Q_PROPERTY(int satelliteCount READ satelliteCount NOTIFY satelliteCountChanged)
    Q_PROPERTY(int batteryLevel READ batteryLevel NOTIFY batteryLevelChanged)
    Q_PROPERTY(int rssi READ rssi NOTIFY rssiChanged)
    Q_PROPERTY(double latitude READ latitude NOTIFY positionChanged)
    Q_PROPERTY(double longitude READ longitude NOTIFY positionChanged)
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY connectionChanged)

    // 【新增】当前登录用户名属性
    Q_PROPERTY(QString currentUsername READ currentUsername WRITE setCurrentUsername NOTIFY currentUsernameChanged)

public:
    explicit DroneBridge(QObject *parent = nullptr);

    QString altitude() const { return m_altitude; }
    double horizontalSpeed() const { return m_speed; }
    double verticalSpeed() const { return m_vSpeed; }
    QString distance() const { return m_dist; }
    int satelliteCount() const { return m_satelliteCount; }
    int batteryLevel() const { return m_batteryLevel; }
    int rssi() const { return m_rssi; }
    double latitude() const { return m_lat; }
    double longitude() const { return m_lon; }
    bool isConnected() const { return m_connected; }

    // 【新增】用户名读写方法
    QString currentUsername() const { return m_username; }
    Q_INVOKABLE void setCurrentUsername(const QString &name) {
        if (m_username != name) {
            m_username = name;
            emit currentUsernameChanged();
        }
    }

    Q_INVOKABLE void toggleConnection();
    Q_INVOKABLE void setSimPosition(double lat, double lon, double alt);

    void manualAltitude(double delta);
    void manualYaw(double delta);
    void manualSpeed(double delta);
    void manualSlide(double delta);

private slots:
    void simulateFlight();

signals:
    void dataChanged();
    void positionChanged();
    void connectionChanged();
    void satelliteCountChanged();
    void batteryLevelChanged();
    void rssiChanged();

    // 【新增】信号
    void currentUsernameChanged();

private:
    QString m_altitude = "0.0";
    double m_speed = 0.0;
    double m_vSpeed = 0.0;
    QString m_dist = "0m, 0°";

    int m_satelliteCount = 0;
    int m_batteryLevel = 0;
    int m_rssi = 0;

    double m_lat = 25.04;
    double m_lon = 102.73;
    double m_angle = 0;
    bool m_connected = false;

    int m_inputActiveCount = 0;

    // 【新增】变量
    QString m_username = "Guest";

    QTimer *m_timer;
};

#endif
