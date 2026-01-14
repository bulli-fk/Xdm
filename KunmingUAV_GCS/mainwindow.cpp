#include "mainwindow.h"
#include <QQmlContext>
#include <QGridLayout>
#include <QHBoxLayout>
#include <QVBoxLayout>
#include <QPushButton>

MainWindow::MainWindow(QWidget *parent)
    : QMainWindow(parent)
{
    setWindowTitle("Kunming UAV GCS");
    resize(1280, 800);
    setStyleSheet("background-color: #2d2d2d;");

    centralWidget = new QWidget(this);
    setCentralWidget(centralWidget);
    QGridLayout *overlapLayout = new QGridLayout(centralWidget);
    overlapLayout->setContentsMargins(0, 0, 0, 0);
    overlapLayout->setSpacing(0);

    myBridge = new DroneBridge(this);

    mapWidget = new QQuickWidget(this);
    mapWidget->rootContext()->setContextProperty("droneBridge", myBridge);
    QUrl mapUrl = QUrl::fromLocalFile("D:/DMZbysj/dmzbysj/KunmingUAV_GCS/map.qml");
    mapWidget->setSource(mapUrl);
    mapWidget->setResizeMode(QQuickWidget::SizeRootObjectToView);
    mapWidget->setStyleSheet("background: transparent;");
    overlapLayout->addWidget(mapWidget, 0, 0);

    // --- 顶部状态栏 ---
    topBar = new QFrame(this);
    topBar->setFixedHeight(50);
    topBar->setStyleSheet("background-color: rgba(0, 0, 0, 180); border-bottom-left-radius: 10px; border-bottom-right-radius: 10px;");

    QHBoxLayout *topBarLayout = new QHBoxLayout(topBar);
    topBarLayout->setContentsMargins(15, 0, 15, 0);

    titleLabel = new QLabel("Kunming UAV GCS", this);
    titleLabel->setStyleSheet("color: white; font-size: 18px; font-weight: bold;");
    topBarLayout->addWidget(titleLabel);

    topBarLayout->addStretch(1);

    // 🔴 卫星显示 (图标+文字)
    satIcon = new QLabel(this);
    satIcon->setPixmap(QPixmap(":/resources/resources/signal.png").scaled(20, 20, Qt::KeepAspectRatio, Qt::SmoothTransformation));
    topBarLayout->addWidget(satIcon);

    satelliteLabel = new QLabel("0", this);
    satelliteLabel->setStyleSheet("color: #888; font-weight: bold; font-family: 'Consolas'; margin-right: 15px;");
    topBarLayout->addWidget(satelliteLabel);

    // 🔴 电量显示 (图标+文字)
    batIcon = new QLabel(this);
    batIcon->setPixmap(QPixmap(":/resources/resources/battery.png").scaled(20, 20, Qt::KeepAspectRatio, Qt::SmoothTransformation));
    topBarLayout->addWidget(batIcon);

    batteryLabel = new QLabel("0%", this);
    batteryLabel->setStyleSheet("color: #888; font-weight: bold; font-family: 'Consolas'; margin-right: 15px;");
    topBarLayout->addWidget(batteryLabel);

    QPushButton *connectBtn = new QPushButton("CONNECT", this);
    connectBtn->setFixedSize(100, 30);
    connectBtn->setStyleSheet("QPushButton { background-color: #8B0000; color: white; border-radius: 4px; font-weight: bold; }");
    topBarLayout->addWidget(connectBtn);

    statusInfo = new QLabel("DISCONNECTED", this);
    statusInfo->setStyleSheet("color: #888; font-weight: bold; margin-left: 10px;");
    topBarLayout->addWidget(statusInfo);

    overlapLayout->addWidget(topBar, 0, 0, Qt::AlignTop);

    // --- 左侧按钮栏 ---
    sideBar = new QFrame(this);
    sideBar->setFixedWidth(120);
    sideBar->setStyleSheet("background-color: rgba(0, 0, 0, 150); border-radius: 8px;");
    QVBoxLayout *sideBtnLayout = new QVBoxLayout(sideBar);
    sideBtnLayout->setSpacing(15);

    auto createBtn = [this](const QString &text) {
        QPushButton *btn = new QPushButton(text, this);
        btn->setFixedHeight(50);
        btn->setStyleSheet("QPushButton { background-color: rgba(255, 255, 255, 30); color: white; border-radius: 5px; font-weight: bold; }");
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

    // --- 信号连接 ---
    connect(connectBtn, &QPushButton::clicked, myBridge, &DroneBridge::toggleConnection);

    connect(myBridge, &DroneBridge::connectionChanged, this, [=](){
        if (myBridge->isConnected()) {
            connectBtn->setText("DISCONNECT");
            connectBtn->setStyleSheet("background-color: #006400; color: white; font-weight: bold;");
            statusInfo->setText("CONNECTED (SIM)");
            statusInfo->setStyleSheet("color: #00FF00; font-weight: bold;");
            satelliteLabel->setStyleSheet("color: #00FF00; font-weight: bold;");
        } else {
            connectBtn->setText("CONNECT");
            connectBtn->setStyleSheet("background-color: #8B0000; color: white; font-weight: bold;");
            statusInfo->setText("DISCONNECTED");
            statusInfo->setStyleSheet("color: #888; font-weight: bold;");
            satelliteLabel->setText("0");
            batteryLabel->setText("0%");
        }
    });

    connect(myBridge, &DroneBridge::dataChanged, this, [=](){
        if(myBridge->isConnected()){
            QString batStr = myBridge->battery();
            batteryLabel->setText(batStr);
            int batVal = batStr.replace("%","").toInt();
            if(batVal < 20) batteryLabel->setStyleSheet("color: #FF4444; font-weight: bold;");
            else batteryLabel->setStyleSheet("color: #00FF00; font-weight: bold;");
            satelliteLabel->setText(QString::number(12 + rand() % 7));
        }
    });
}

MainWindow::~MainWindow() {}
void MainWindow::resizeEvent(QResizeEvent *event) { QMainWindow::resizeEvent(event); }
