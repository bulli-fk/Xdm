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

    // 🔴 核心修复：每帧循环开始时默认归零速度显示。
    // 只有在按键按下调用 manual 函数更新后，本帧才会显示实时速度
    m_vSpeed = "0.0";
    m_speed = "0.0";

    // 计算与Home点的距离 (25.04, 102.73)
    double d = qSqrt(qPow(m_lat - 25.04, 2) + qPow(m_lon - 102.73, 2)) * 111000;
    int displayAngle = static_cast<int>(m_angle) % 360;
    if (displayAngle < 0) displayAngle += 360;

    m_dist = QString::number((int)d) + "m, " + QString::number(displayAngle) + "°";
    emit dataChanged();
}

void DroneBridge::manualAltitude(double delta) {
    double alt = m_altitude.toDouble() + delta;
    m_altitude = QString::number(qMax(0.0, alt), 'f', 1);
    // 赋予垂直速度数值
    m_vSpeed = QString::number(qAbs(delta * 20.0), 'f', 1);
}

void DroneBridge::manualYaw(double delta) {
    m_angle += delta;
    if (m_angle < 0) m_angle += 360;
    if (m_angle >= 360) m_angle -= 360;
    emit positionChanged(); // 触发 QML 图标实时旋转
}

void DroneBridge::manualSpeed(double delta) {
    if (!m_connected) return;

    // 🔴 矢量运动修正：0度为正北(上)
    double rad = (90.0 - m_angle) * (M_PI / 180.0);
    double moveStep = delta * 0.000015;

    // 纬度(Lat)增加向北，经度(Lon)增加向东
    m_lat += moveStep * qSin(rad);
    m_lon += moveStep * qCos(rad);

    // 赋予水平速度数值
    m_speed = QString::number(qAbs(delta * 10.0), 'f', 1);
    emit positionChanged();
}

void DroneBridge::manualSlide(double delta) {
    if (!m_connected) return;
    // 平移方向为机头 + 90度
    double rad = (90.0 - (m_angle + 90.0)) * (M_PI / 180.0);
    double moveStep = delta * 0.000015;

    m_lat += moveStep * qSin(rad);
    m_lon += moveStep * qCos(rad);

    m_speed = QString::number(qAbs(delta * 10.0), 'f', 1);
    emit positionChanged();
}
