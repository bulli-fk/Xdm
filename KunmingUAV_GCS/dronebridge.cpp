#include "dronebridge.h"

DroneBridge::DroneBridge(QObject *parent) : QObject(parent)
{
    m_timer = new QTimer(this);
    connect(m_timer, &QTimer::timeout, this, &DroneBridge::simulateFlight);
}

void DroneBridge::toggleConnection()
{
    m_connected = !m_connected;
    emit connectionChanged();

    if (m_connected) {
        m_altitude = "0.0";
        m_battery = "100%";
        m_lat = 25.04;
        m_lon = 102.73;
        m_angle = 0;
        m_timer->start(100);
    } else {
        m_timer->stop();
        m_speed = "0.0";
        m_vSpeed = "0.0";
        m_dist = "0m, 0°";
        emit dataChanged();
    }
}

void DroneBridge::simulateFlight()
{
    if (!m_connected) return;

    // 1. 位置模拟
    m_angle += 0.02;
    m_lat = 25.04 + 0.002 * qSin(m_angle);
    m_lon = 102.73 + 0.002 * qCos(m_angle);
    emit positionChanged();

    // 2. 数据模拟
    // 高度
    double alt = 100 + 10 * qSin(m_angle);
    m_altitude = QString::number(alt, 'f', 1);

    // 水平速度
    double hSpd = 12 + (rand() % 3);
    m_speed = QString::number(hSpd, 'f', 1);

    // 垂直速度 (模拟一点波动)
    double vSpd = (rand() % 10) / 10.0;
    m_vSpeed = QString::number(vSpd, 'f', 1);

    // Home点距离 (模拟简单的变化)
    int dist = (int)(200 + 50 * qCos(m_angle));
    int bear = (int)(m_angle * 57.3) % 360; // 简单的角度模拟
    m_dist = QString::number(dist) + "m, " + QString::number(abs(bear)) + "°";

    // 电池
    static int tick = 0;
    if (tick++ % 100 == 0) {
         int bat = m_battery.replace("%","").toInt();
         if (bat > 0) bat--;
         m_battery = QString::number(bat) + "%";
    }

    emit dataChanged();
}
