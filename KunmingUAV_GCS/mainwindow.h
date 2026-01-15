#ifndef MAINWINDOW_H
#define MAINWINDOW_H

#include <QMainWindow>
#include <QQuickWidget>
#include <QLabel>
#include <QPushButton>
#include <QTimer>
#include <QSet>
#include <QFrame>
#include "dronebridge.h"

class MainWindow : public QMainWindow
{
    Q_OBJECT

public:
    MainWindow(QWidget *parent = nullptr);
    ~MainWindow();

protected:
    // 事件过滤器和按键事件重写
    bool eventFilter(QObject *obj, QEvent *event) override;
    void resizeEvent(QResizeEvent *e) override;
    void keyPressEvent(QKeyEvent *e) override;
    void keyReleaseEvent(QKeyEvent *e) override;

private slots:
    void onManualBtnClicked();
    void processControlLoop();

private:
    QWidget *centralWidget;
    QQuickWidget *mapWidget;
    DroneBridge *myBridge;

    // --- 顶部状态栏控件 ---
    QFrame *topBar;
    QLabel *titleLabel;
    QLabel *satIcon;
    QLabel *satelliteLabel;
    QLabel *batIcon;
    QLabel *batteryLabel;
    QPushButton *connectBtn;
    QLabel *statusInfo;

    // --- 左侧按钮栏 ---
    QFrame *sideBar;
    QPushButton *routePlanBtn;
    QPushButton *manualControlBtn;
    QPushButton *systemSettingsBtn;

    // --- 手动控制相关 ---
    QWidget *manualWindow;
    bool m_isManualActive;
    QSet<int> m_pressedKeys;
    QTimer *m_controlTimer;
};

#endif // MAINWINDOW_H
