#include "mainwindow.h"
#include <QQmlContext>
#include <QGridLayout>
#include <QHBoxLayout>
#include <QVBoxLayout>
#include <QPushButton>

MainWindow::MainWindow(QWidget *parent)
    : QMainWindow(parent)
{
    // 1. 窗口初始化
    setWindowTitle("Kunming UAV GCS");
    resize(1280, 800);
    setStyleSheet("background-color: #2d2d2d;");

    centralWidget = new QWidget(this);
    setCentralWidget(centralWidget);
    QGridLayout *overlapLayout = new QGridLayout(centralWidget);
    overlapLayout->setContentsMargins(0, 0, 0, 0);
    overlapLayout->setSpacing(0);

    // 2. 初始化模拟器桥梁
    myBridge = new DroneBridge(this);

    // 3. 地图层
    mapWidget = new QQuickWidget(this);
    mapWidget->rootContext()->setContextProperty("droneBridge", myBridge);
    // 确保路径正确
    QUrl mapUrl = QUrl::fromLocalFile("D:/DMZbysj/dmzbysj/KunmingUAV_GCS/map.qml");
    mapWidget->setSource(mapUrl);
    mapWidget->setResizeMode(QQuickWidget::SizeRootObjectToView);
    mapWidget->setStyleSheet("background: transparent;");
    overlapLayout->addWidget(mapWidget, 0, 0);

    // 4. 顶部栏 (TopBar)
    topBar = new QFrame(this);
    topBar->setFixedHeight(50);
    topBar->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Fixed);
    topBar->setStyleSheet("background-color: rgba(0, 0, 0, 180); border-bottom-left-radius: 10px; border-bottom-right-radius: 10px;");

    QHBoxLayout *topBarLayout = new QHBoxLayout(topBar);
    topBarLayout->setContentsMargins(15, 0, 15, 0);
    titleLabel = new QLabel("Kunming UAV GCS", this);
    titleLabel->setStyleSheet("color: white; font-size: 18px; font-weight: bold; font-family: 'Arial';");
    topBarLayout->addWidget(titleLabel);
    topBarLayout->addStretch(1);

    QPushButton *connectBtn = new QPushButton("CONNECT", this);
    connectBtn->setFixedSize(100, 30);
    connectBtn->setCursor(Qt::PointingHandCursor);
    connectBtn->setStyleSheet("QPushButton { background-color: #8B0000; color: white; border: 1px solid #FF4444; border-radius: 4px; font-weight: bold; }");
    topBarLayout->addWidget(connectBtn);

    statusInfo = new QLabel("DISCONNECTED", this);
    statusInfo->setStyleSheet("color: #888; font-weight: bold; margin-left: 10px;");
    topBarLayout->addWidget(statusInfo);
    overlapLayout->addWidget(topBar, 0, 0, Qt::AlignTop);

    // 5. 左侧按钮栏 (SideBar)
    sideBar = new QFrame(this);
    sideBar->setFixedWidth(120);
    sideBar->setSizePolicy(QSizePolicy::Fixed, QSizePolicy::Minimum);
    sideBar->setStyleSheet("background-color: rgba(0, 0, 0, 150); border-radius: 8px;");

    QVBoxLayout *sideBtnLayout = new QVBoxLayout(sideBar);
    sideBtnLayout->setSpacing(15);
    sideBtnLayout->setContentsMargins(10, 20, 10, 20);

    auto createBtn = [this](const QString &text) -> QPushButton* {
        QPushButton *btn = new QPushButton(text, this);
        btn->setFixedHeight(50);
        btn->setCursor(Qt::PointingHandCursor);
        btn->setStyleSheet(
            "QPushButton { background-color: rgba(255, 255, 255, 30); color: white; border: 1px solid rgba(255,255,255,50); border-radius: 5px; font-weight: bold; }"
            "QPushButton:hover { background-color: rgba(30, 144, 255, 150); border-color: #1E90FF; }"
            "QPushButton:pressed { background-color: rgba(30, 144, 255, 200); }"
        );
        return btn;
    };

    routePlanBtn = createBtn("航线规划");
    flightMonitorBtn = createBtn("飞行监控");
    systemSettingsBtn = createBtn("系统设置");

    sideBtnLayout->addWidget(routePlanBtn);
    sideBtnLayout->addWidget(flightMonitorBtn);
    sideBtnLayout->addWidget(systemSettingsBtn);
    sideBtnLayout->addStretch(1);

    overlapLayout->addWidget(sideBar, 0, 0, Qt::AlignLeft | Qt::AlignVCenter);

    // 🔴 6. 注意：之前的仪表盘代码已被删除，因为现在由 QML 直接显示

    // 信号连接
    connect(connectBtn, &QPushButton::clicked, myBridge, &DroneBridge::toggleConnection);
    connect(myBridge, &DroneBridge::connectionChanged, this, [=](){
        if (myBridge->isConnected()) {
            connectBtn->setText("DISCONNECT");
            connectBtn->setStyleSheet("QPushButton { background-color: #006400; color: white; border: 1px solid #00FF00; }");
            statusInfo->setText("CONNECTED (SIM)");
            statusInfo->setStyleSheet("color: #00FF00; font-weight: bold; margin-left: 10px;");
        } else {
            connectBtn->setText("CONNECT");
            connectBtn->setStyleSheet("QPushButton { background-color: #8B0000; color: white; border: 1px solid #FF4444; }");
            statusInfo->setText("DISCONNECTED");
            statusInfo->setStyleSheet("color: #888; font-weight: bold; margin-left: 10px;");
        }
    });
}

MainWindow::~MainWindow() {}
void MainWindow::resizeEvent(QResizeEvent *event) { QMainWindow::resizeEvent(event); }
