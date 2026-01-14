#ifndef DRONEBRIDGE_H
#define DRONEBRIDGE_H

#include <QObject>
#include <QTimer>
#include <QtMath>

class DroneBridge : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString altitude READ altitude NOTIFY dataChanged)
    Q_PROPERTY(QString horizontalSpeed READ horizontalSpeed NOTIFY dataChanged)
    Q_PROPERTY(QString verticalSpeed READ verticalSpeed NOTIFY dataChanged)
    Q_PROPERTY(QString distance READ distance NOTIFY dataChanged)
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

    // 🔴 手动控制接口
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

private:
    QString m_altitude = "0.0";
    QString m_speed = "0.0";
    QString m_vSpeed = "0.0";
    QString m_dist = "0m, 0°";
    QString m_battery = "100%";
    double m_lat = 25.04;
    double m_lon = 102.73;
    double m_angle = 0; // 航向角
    bool m_connected = false;
    QTimer *m_timer;
};

#endif
