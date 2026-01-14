#include "dronebridge.h"
#include <QtMath>

DroneBridge::DroneBridge(QObject *parent) : QObject(parent) {
    m_timer = new QTimer(this);
    connect(m_timer, &QTimer::timeout, this, &DroneBridge::simulateFlight);
}

void DroneBridge::toggleConnection() {
    m_connected = !m_connected;
    emit connectionChanged();
    if (m_connected) m_timer->start(30);
    else m_timer->stop();
}

void DroneBridge::simulateFlight() {
    if (!m_connected) return;

    // 默认重置速度，实现松开按键即显示为 0
    m_speed = "0.0";
    m_vSpeed = "0.0";

    double d = qSqrt(qPow(m_lat - 25.04, 2) + qPow(m_lon - 102.73, 2)) * 111000;
    int displayAngle = static_cast<int>(m_angle) % 360;
    if (displayAngle < 0) displayAngle += 360;

    m_dist = QString::number((int)d) + "m, " + QString::number(displayAngle) + "°";
    emit dataChanged();
}

void DroneBridge::manualAltitude(double delta) {
    double alt = m_altitude.toDouble() + delta;
    m_altitude = QString::number(qMax(0.0, alt), 'f', 1);
    m_vSpeed = "2.0"; // 固定垂直速度
    emit dataChanged();
}

void DroneBridge::manualYaw(double delta) {
    m_angle += delta;
    if (m_angle < 0) m_angle += 360;
    if (m_angle >= 360) m_angle -= 360;
    emit positionChanged();
    emit dataChanged();
}

void DroneBridge::manualSpeed(double delta) {
    if (!m_connected) return;
    double rad = (90.0 - m_angle) * (M_PI / 180.0);
    double moveStep = delta * 0.000015;
    m_lat += moveStep * qSin(rad);
    m_lon += moveStep * qCos(rad);
    m_speed = "4.0"; // 固定水平速度
    emit positionChanged();
    emit dataChanged();
}

void DroneBridge::manualSlide(double delta) {
    if (!m_connected) return;
    double rad = (90.0 - (m_angle + 90.0)) * (M_PI / 180.0);
    double moveStep = delta * 0.000015;
    m_lat += moveStep * qSin(rad);
    m_lon += moveStep * qCos(rad);
    m_speed = "4.0";
    emit positionChanged();
    emit dataChanged();
}
