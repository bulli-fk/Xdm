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

class MainWindow : public QMainWindow
{
    Q_OBJECT

public:
    MainWindow(QWidget *parent = nullptr);
    ~MainWindow();

protected:
    void resizeEvent(QResizeEvent *event) override;

private:
    // 地图组件
    QQuickWidget *mapWidget;
    
    // 顶部状态栏组件
    QFrame *topBar;
    QLabel *titleLabel;
    QLabel *batteryLabel;
    QLabel *satelliteLabel;
    QLabel *signalLabel;
    QLabel *modeLabel;
    
    // 左侧工具栏组件
    QFrame *sideBar;
    QPushButton *routePlanBtn;
    QPushButton *flightMonitorBtn;
    QPushButton *systemSettingsBtn;
    
    // 仪表盘组件
    QFrame *dashboard;
    QLabel *altitudeLabel;
    QLabel *speedLabel;
    QLabel *distanceLabel;
    
    // 主容器
    QWidget *centralWidget;
    QVBoxLayout *mainLayout;
    QHBoxLayout *contentLayout;
};

#endif // MAINWINDOW_H
