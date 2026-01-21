#include "dronebridge.h"
#include <QtMath>
#include <QTime>

DroneBridge::DroneBridge(QObject *parent) : QObject(parent) {
    qsrand(QTime::currentTime().msec());
    m_timer = new QTimer(this);
    connect(m_timer, &QTimer::timeout, this, &DroneBridge::simulateFlight);
    m_inputActiveCount = 0;
}

void DroneBridge::toggleConnection() {
    m_connected = !m_connected;

    if (!m_connected) {
        m_timer->stop();
        m_satelliteCount = 0;
        m_batteryLevel = 0;
        m_rssi = 0;
        m_speed = 0.0;
        m_vSpeed = 0.0;

        emit satelliteCountChanged();
        emit batteryLevelChanged();
        emit rssiChanged();
        emit dataChanged();
    } else {
        m_timer->start(100);
        m_batteryLevel = 100;
        m_rssi = 100;
        emit rssiChanged();
    }
    emit connectionChanged();
}

void DroneBridge::setSimPosition(double lat, double lon, double alt) {
    m_lat = lat;
    m_lon = lon;
    m_altitude = QString::number(qMax(0.0, alt), 'f', 1);
    emit positionChanged();
    emit dataChanged();
}

void DroneBridge::simulateFlight() {
    if (!m_connected) return;

    m_satelliteCount = 12 + qrand() % 7;
    emit satelliteCountChanged();

    static int tick = 0;
    if (++tick % 100 == 0 && m_batteryLevel > 0) {
        m_batteryLevel--;
    }
    emit batteryLevelChanged();

    m_rssi = 90 + (qrand() % 11);
    emit rssiChanged();

    if (m_inputActiveCount > 0) {
        m_inputActiveCount--;
    } else {
        m_speed = 0.0;
        m_vSpeed = 0.0;
    }

    double d = qSqrt(qPow(m_lat - 25.04, 2) + qPow(m_lon - 102.73, 2)) * 111000;
    int displayAngle = static_cast<int>(m_angle) % 360;
    if (displayAngle < 0) displayAngle += 360;

    m_dist = QString::number((int)d) + "m, " + QString::number(displayAngle) + "°";

    emit dataChanged();
}

void DroneBridge::manualAltitude(double delta) {
    if (!m_connected) return;
    m_inputActiveCount = 5;
    double alt = m_altitude.toDouble() + delta;
    m_altitude = QString::number(qMax(0.0, alt), 'f', 1);
    m_vSpeed = (delta > 0 ? 2.5 : -2.5) + (qrand() % 5)/10.0;
    emit dataChanged();
}

void DroneBridge::manualYaw(double delta) {
    if (!m_connected) return;
    m_angle += delta;
    if (m_angle < 0) m_angle += 360;
    if (m_angle >= 360) m_angle -= 360;
    emit positionChanged();
    emit dataChanged();
}

void DroneBridge::manualSpeed(double delta) {
    if (!m_connected) return;
    m_inputActiveCount = 5;
    double rad = (90.0 - m_angle) * (M_PI / 180.0);
    double moveStep = delta * 0.000015;
    m_lat += moveStep * qSin(rad);
    m_lon += moveStep * qCos(rad);
    m_speed = (qAbs(delta) * 6.0) + (qrand() % 5)/10.0;
    emit positionChanged();
    emit dataChanged();
}

void DroneBridge::manualSlide(double delta) {
    if (!m_connected) return;
    m_inputActiveCount = 5;
    double rad = (90.0 - (m_angle + 90.0)) * (M_PI / 180.0);
    double moveStep = delta * 0.000015;
    m_lat += moveStep * qSin(rad);
    m_lon += moveStep * qCos(rad);
    m_speed = (qAbs(delta) * 6.0) + (qrand() % 5)/10.0;
    emit positionChanged();
    emit dataChanged();
}
