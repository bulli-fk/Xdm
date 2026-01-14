#ifndef MAINWINDOW_H
#define MAINWINDOW_H

#include <QMainWindow>
#include <QWidget>
#include <QVBoxLayout>
#include <QHBoxLayout>
#include <QLabel>
#include <QPushButton>
#include <QFrame>
#include <QResizeEvent>
#include <QQuickWidget>
#include <QQmlContext>

#include "dronebridge.h"

class MainWindow : public QMainWindow
{
    Q_OBJECT

public:
    MainWindow(QWidget *parent = nullptr);
    ~MainWindow();

protected:
    void resizeEvent(QResizeEvent *event) override;

private:
    QQuickWidget *mapWidget;
    DroneBridge *myBridge;

    QFrame *topBar;
    QLabel *titleLabel;

    // 🔴 状态图标与数据标签
    QLabel *satIcon;
    QLabel *satelliteLabel;
    QLabel *batIcon;
    QLabel *batteryLabel;
    QLabel *statusInfo;

    QFrame *sideBar;
    QPushButton *routePlanBtn;
    QPushButton *flightMonitorBtn;
    QPushButton *systemSettingsBtn;

    QLabel *altLabel;
    QLabel *speedLabel;
    QLabel *distLabel;

    QWidget *centralWidget;
};

#endif // MAINWINDOW_H
