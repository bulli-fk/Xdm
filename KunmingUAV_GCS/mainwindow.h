#ifndef MAINWINDOW_H
#define MAINWINDOW_H

#include <QMainWindow>
#include <QTimer>
#include <QLabel>
#include <QPushButton>
#include <QQuickWidget>
#include <QSet>
#include "dronebridge.h"

class MainWindow : public QMainWindow
{
    Q_OBJECT

public:
    explicit MainWindow(QWidget *parent = nullptr);
    ~MainWindow();

    // 设置当前用户的接口
    void setCurrentUser(const QString &username);

protected:
    bool eventFilter(QObject *obj, QEvent *event) override;
    void resizeEvent(QResizeEvent *event) override;
    void keyPressEvent(QKeyEvent *event) override;
    void keyReleaseEvent(QKeyEvent *event) override;

private slots:
    void onManualBtnClicked();
    void processControlLoop();

private:
    QWidget *centralWidget;
    QQuickWidget *mapWidget;
    DroneBridge *myBridge;

    QFrame *topBar;
    QFrame *sideBar;
    QLabel *titleLabel;
    QLabel *satIcon;
    QLabel *satelliteLabel;
    QLabel *batIcon;
    QLabel *batteryLabel;
    QPushButton *connectBtn;
    QLabel *statusInfo;

    // 左侧菜单按钮
    QPushButton *routePlanBtn;
    QPushButton *manualControlBtn;
    QPushButton *systemSettingsBtn; // 对应 "航线设置"
    QPushButton *routeManagerBtn;   // 【新增】航线管理按钮

    QWidget *manualWindow;
    bool m_isManualActive;
    QSet<int> m_pressedKeys;
    QTimer *m_controlTimer;
};

#endif // MAINWINDOW_H
