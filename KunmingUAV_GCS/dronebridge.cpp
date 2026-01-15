#include "dronebridge.h"
#include <QtMath>
#include <QTime>

DroneBridge::DroneBridge(QObject *parent) : QObject(parent) {
    qsrand(QTime::currentTime().msec());
    m_timer = new QTimer(this);
    connect(m_timer, &QTimer::timeout, this, &DroneBridge::simulateFlight);
    m_inputActiveCount = 0; // 初始化
}

void DroneBridge::toggleConnection() {
    m_connected = !m_connected;

    if (!m_connected) {
        m_timer->stop();
        m_satelliteCount = 0;
        m_batteryLevel = 0;
        m_speed = 0.0;
        m_vSpeed = 0.0;
        emit satelliteCountChanged();
        emit batteryLevelChanged();
        emit dataChanged();
    } else {
        m_timer->start(100);
        m_batteryLevel = 100;
    }
    emit connectionChanged();
}

void DroneBridge::simulateFlight() {
    if (!m_connected) return;

    // 1. 模拟卫星信号
    m_satelliteCount = 12 + qrand() % 7;
    emit satelliteCountChanged();

    // 2. 模拟电量
    static int tick = 0;
    if (++tick % 100 == 0 && m_batteryLevel > 0) {
        m_batteryLevel--;
    }
    emit batteryLevelChanged();

    // 3. 速度控制逻辑 (修改核心)
    if (m_inputActiveCount > 0) {
        // 如果正在操作(计数器>0)，递减计数器，保留手动设置的速度
        m_inputActiveCount--;
    } else {
        // 如果没操作了，强制速度归零
        m_speed = 0.0;
        m_vSpeed = 0.0;
    }

    // 4. 计算Home点距离
    double d = qSqrt(qPow(m_lat - 25.04, 2) + qPow(m_lon - 102.73, 2)) * 111000;
    int displayAngle = static_cast<int>(m_angle) % 360;
    if (displayAngle < 0) displayAngle += 360;

    m_dist = QString::number((int)d) + "m, " + QString::number(displayAngle) + "°";

    emit dataChanged();
}

void DroneBridge::manualAltitude(double delta) {
    if (!m_connected) return;

    m_inputActiveCount = 5; // 激活操作状态 (保持约0.5秒)

    double alt = m_altitude.toDouble() + delta;
    m_altitude = QString::number(qMax(0.0, alt), 'f', 1);

    // 设置垂直速度
    m_vSpeed = (delta > 0 ? 2.5 : -2.5) + (qrand() % 5)/10.0;

    emit dataChanged();
}

void DroneBridge::manualYaw(double delta) {
    if (!m_connected) return;

    // 旋转通常不产生水平速度，所以这里不强制激活速度显示
    // 如果你希望旋转也显示速度，可以把下面这行取消注释
    // m_inputActiveCount = 5;

    m_angle += delta;
    if (m_angle < 0) m_angle += 360;
    if (m_angle >= 360) m_angle -= 360;

    double d = qSqrt(qPow(m_lat - 25.04, 2) + qPow(m_lon - 102.73, 2)) * 111000;
    int displayAngle = static_cast<int>(m_angle);
    m_dist = QString::number((int)d) + "m, " + QString::number(displayAngle) + "°";

    emit positionChanged();
    emit dataChanged();
}

void DroneBridge::manualSpeed(double delta) {
    if (!m_connected) return;

    m_inputActiveCount = 5; // 激活操作状态

    double rad = (90.0 - m_angle) * (M_PI / 180.0);
    double moveStep = delta * 0.000015;
    m_lat += moveStep * qSin(rad);
    m_lon += moveStep * qCos(rad);

    // 设置水平速度
    m_speed = (qAbs(delta) * 6.0) + (qrand() % 5)/10.0;

    emit positionChanged();
    emit dataChanged();
}

void DroneBridge::manualSlide(double delta) {
    if (!m_connected) return;

    m_inputActiveCount = 5; // 激活操作状态

    double rad = (90.0 - (m_angle + 90.0)) * (M_PI / 180.0);
    double moveStep = delta * 0.000015;
    m_lat += moveStep * qSin(rad);
    m_lon += moveStep * qCos(rad);

    // 设置水平速度
    m_speed = (qAbs(delta) * 6.0) + (qrand() % 5)/10.0;

    emit positionChanged();
    emit dataChanged();
}
