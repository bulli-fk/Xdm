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
#include <QKeyEvent>
#include <QSet>
#include <QTimer>

#include "dronebridge.h"

class MainWindow : public QMainWindow
{
    Q_OBJECT

public:
    MainWindow(QWidget *parent = nullptr);
    ~MainWindow();

protected:
    void resizeEvent(QResizeEvent *event) override;
    bool eventFilter(QObject *obj, QEvent *event) override;
    void keyPressEvent(QKeyEvent *event) override;
    void keyReleaseEvent(QKeyEvent *event) override;

private slots:
    void processControlLoop();
    void onManualBtnClicked();

private:
    QQuickWidget *mapWidget;
    DroneBridge *myBridge;

    // --- 顶部栏组件 ---
    QFrame *topBar;
    QLabel *titleLabel;
    QLabel *satIcon;
    QLabel *satelliteLabel;
    QLabel *batIcon;
    QLabel *batteryLabel;
    QLabel *statusInfo;
    QPushButton *connectBtn;

    // --- 左侧工具栏组件 ---
    QFrame *sideBar;
    QPushButton *routePlanBtn;
    QPushButton *manualControlBtn;
    QPushButton *systemSettingsBtn;

    // --- 变量控制 ---
    QWidget *manualWindow;
    QSet<int> m_pressedKeys;
    QTimer *m_controlTimer;
    bool m_isManualActive;

    QWidget *centralWidget;
};

#endif
