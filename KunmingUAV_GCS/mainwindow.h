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

// 🔴 1. 引入我们的桥梁头文件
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
    // 地图组件
    QQuickWidget *mapWidget;

    // 🔴 2. 核心：添加桥梁指针
    DroneBridge *myBridge;

    // 顶部状态栏组件
    QFrame *topBar;
    QLabel *titleLabel;

    // 顶部右侧的状态 Label (连接后会变)
    QLabel *statusInfo;

    // 左侧工具栏组件
    QFrame *sideBar;
    QPushButton *routePlanBtn;
    QPushButton *flightMonitorBtn;
    QPushButton *systemSettingsBtn;

    // 仪表盘组件
    QFrame *dashboard;

    // 🔴 3. 变量名修正
    // 我把名字改短了，为了和刚才给你的 .cpp 代码保持一致
    // 这样 connect 信号槽的时候才不会报错
    QLabel *altLabel;   // 对应 .cpp 里的 altLabel
    QLabel *speedLabel; // 对应 .cpp 里的 speedLabel
    QLabel *distLabel;  // 对应 .cpp 里的 distLabel (显示电量/距离)

    // 主容器
    QWidget *centralWidget;
    // 下面这两个布局指针如果 .cpp 里没用到成员变量，其实可以删掉，保留也没事
    QVBoxLayout *mainLayout;
    QHBoxLayout *contentLayout;
};

#endif // MAINWINDOW_H
