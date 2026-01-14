#ifndef DRONEBRIDGE_H
#define DRONEBRIDGE_H

#include <QObject>
#include <QTimer>
#include <QtMath>

class DroneBridge : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString altitude READ altitude NOTIFY dataChanged)
    Q_PROPERTY(QString horizontalSpeed READ horizontalSpeed NOTIFY dataChanged) // 改名：水平速度
    Q_PROPERTY(QString verticalSpeed READ verticalSpeed NOTIFY dataChanged)     // 新增：垂直速度
    Q_PROPERTY(QString distance READ distance NOTIFY dataChanged)               // 新增：Home点距离
    Q_PROPERTY(QString battery READ battery NOTIFY dataChanged)
    Q_PROPERTY(double latitude READ latitude NOTIFY positionChanged)
    Q_PROPERTY(double longitude READ longitude NOTIFY positionChanged)
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY connectionChanged)

public:
    explicit DroneBridge(QObject *parent = nullptr);

    QString altitude() const { return m_altitude; }
    QString horizontalSpeed() const { return m_speed; }
    QString verticalSpeed() const { return m_vSpeed; }
    QString distance() const { return m_dist; }
    QString battery() const { return m_battery; }
    double latitude() const { return m_lat; }
    double longitude() const { return m_lon; }
    bool isConnected() const { return m_connected; }

    Q_INVOKABLE void toggleConnection();

private slots:
    void simulateFlight();

signals:
    void dataChanged();
    void positionChanged();
    void connectionChanged();

private:
    QString m_altitude = "0.0";
    QString m_speed = "0.0";
    QString m_vSpeed = "0.0"; // 垂直速度
    QString m_dist = "0m, 0°"; // 距离和角度
    QString m_battery = "0%";

    double m_lat = 0;
    double m_lon = 0;
    double m_angle = 0;

    bool m_connected = false;
    QTimer *m_timer;
};

#endif // DRONEBRIDGE_H
