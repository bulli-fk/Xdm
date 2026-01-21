#include "mainwindow.h"
#include <QApplication>
#include <QGridLayout>
#include <QGroupBox>
#include <QEvent>
#include <QKeyEvent>
#include <QPixmap>
#include <QHBoxLayout>
#include <QVBoxLayout>
#include <QQmlContext>
#include <QQuickItem>
#include <QDebug>

MainWindow::MainWindow(QWidget *parent)
    : QMainWindow(parent), manualWindow(nullptr), m_isManualActive(false)
{
    setWindowTitle("Kunming UAV GCS");
    resize(1280, 800);
    setStyleSheet("background-color: #2d2d2d;");

    qApp->installEventFilter(this);

    centralWidget = new QWidget(this);
    setCentralWidget(centralWidget);
    QGridLayout *overlapLayout = new QGridLayout(centralWidget);
    overlapLayout->setContentsMargins(0, 0, 0, 0);

    myBridge = new DroneBridge(this);

    mapWidget = new QQuickWidget(this);
    mapWidget->rootContext()->setContextProperty("droneBridge", myBridge);
    mapWidget->setSource(QUrl::fromLocalFile("D:/DMZbysj/dmzbysj/KunmingUAV_GCS/map.qml"));
    mapWidget->setResizeMode(QQuickWidget::SizeRootObjectToView);
    mapWidget->setStyleSheet("background: transparent;");
    overlapLayout->addWidget(mapWidget, 0, 0);

    // --- 顶部状态栏 ---
    topBar = new QFrame(this);
    topBar->setFixedHeight(50);
    topBar->setStyleSheet("background-color: rgba(0, 0, 0, 180); border-bottom-left-radius: 10px; border-bottom-right-radius: 10px;");
    QHBoxLayout *topBarLayout = new QHBoxLayout(topBar);

    titleLabel = new QLabel("Kunming UAV GCS", this);
    titleLabel->setStyleSheet("color: white; font-weight: bold; font-size: 16px;");
    topBarLayout->addWidget(titleLabel);
    topBarLayout->addStretch(1);

    // 1. 卫星
    satIcon = new QLabel(this);
    satIcon->setPixmap(QPixmap(":/resources/resources/signal.png").scaled(18, 18, Qt::KeepAspectRatio));
    topBarLayout->addWidget(satIcon);

    satelliteLabel = new QLabel("0", this);
    satelliteLabel->setStyleSheet("color: #00FF00; font-weight: bold; margin-right: 15px;");
    topBarLayout->addWidget(satelliteLabel);

    // 2. 遥控
    QLabel *rcIcon = new QLabel(this);
    rcIcon->setPixmap(QPixmap(":/resources/resources/rc_icon.png").scaled(18, 18, Qt::KeepAspectRatio));
    topBarLayout->addWidget(rcIcon);

    QLabel *rcLabel = new QLabel("0dBm", this);
    rcLabel->setStyleSheet("color: #00FF00; font-weight: bold; margin-right: 15px;");
    topBarLayout->addWidget(rcLabel);

    // 3. 电池
    batIcon = new QLabel(this);
    batIcon->setPixmap(QPixmap(":/resources/resources/battery.png").scaled(18, 18, Qt::KeepAspectRatio));
    topBarLayout->addWidget(batIcon);

    batteryLabel = new QLabel("0%", this);
    batteryLabel->setStyleSheet("color: #00FF00; font-weight: bold; margin-right: 15px;");
    topBarLayout->addWidget(batteryLabel);

    // 连接按钮
    connectBtn = new QPushButton("CONNECT", this);
    connectBtn->setFixedSize(100, 30);
    connectBtn->setStyleSheet("background-color: #8B0000; color: white; border-radius: 4px; font-weight: bold;");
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

    // 统一样式的 Helper Lambda
    auto createBtn = [this](const QString &t) {
        QPushButton *b = new QPushButton(t, this);
        b->setFixedHeight(50);
        b->setFocusPolicy(Qt::NoFocus);
        b->setStyleSheet("color: white; background: rgba(255,255,255,30); border-radius: 5px; font-weight: bold;");
        return b;
    };

    routePlanBtn = createBtn("航线规划");
    manualControlBtn = createBtn("手动飞行");
    systemSettingsBtn = createBtn("航线设置");
    routeManagerBtn = createBtn("航线管理"); // 【新增】创建按钮

    // 按顺序添加到布局
    sideBtnLayout->addWidget(routePlanBtn);
    sideBtnLayout->addWidget(manualControlBtn);
    sideBtnLayout->addWidget(systemSettingsBtn);
    sideBtnLayout->addWidget(routeManagerBtn); // 【新增】加入布局

    sideBtnLayout->addStretch(1);
    overlapLayout->addWidget(sideBar, 0, 0, Qt::AlignLeft | Qt::AlignVCenter);

    m_controlTimer = new QTimer(this);
    connect(m_controlTimer, &QTimer::timeout, this, &MainWindow::processControlLoop);
    m_controlTimer->start(30);

    // 信号连接
    connect(connectBtn, &QPushButton::clicked, myBridge, &DroneBridge::toggleConnection);

    connect(myBridge, &DroneBridge::connectionChanged, this, [=](){
        bool isC = myBridge->isConnected();
        connectBtn->setText(isC ? "DISCONNECT" : "CONNECT");
        connectBtn->setStyleSheet(isC ? "background: #006400; color: white; border-radius: 4px; font-weight: bold;"
                                      : "background: #8B0000; color: white; border-radius: 4px; font-weight: bold;");
        statusInfo->setText(isC ? "CONNECTED (SIM)" : "DISCONNECTED");
        statusInfo->setStyleSheet(isC ? "color: #00FF00; font-weight: bold; margin-left: 10px;"
                                      : "color: #888; font-weight: bold; margin-left: 10px;");
    });

    connect(myBridge, &DroneBridge::satelliteCountChanged, this, [=](){
        satelliteLabel->setText(QString::number(myBridge->satelliteCount()));
    });

    connect(myBridge, &DroneBridge::batteryLevelChanged, this, [=](){
        batteryLabel->setText(QString::number(myBridge->batteryLevel()) + "%");
    });

    connect(myBridge, &DroneBridge::rssiChanged, this, [=](){
        rcLabel->setText(QString::number(myBridge->rssi()) + "dBm");
    });

    connect(manualControlBtn, &QPushButton::clicked, this, &MainWindow::onManualBtnClicked);

    // QML 交互信号
    connect(routePlanBtn, &QPushButton::clicked, this, [=](){
        QObject *rootObject = mapWidget->rootObject();
        if (rootObject) {
            QMetaObject::invokeMethod(rootObject, "toggleRoutePlanner");
        }
    });

    connect(systemSettingsBtn, &QPushButton::clicked, this, [=](){
        QObject *rootObject = mapWidget->rootObject();
        if (rootObject) {
            QMetaObject::invokeMethod(rootObject, "toggleRouteSettings");
        }
    });

    // 【新增】连接“航线管理”按钮 -> 调用 QML 的 openRouteManager
    connect(routeManagerBtn, &QPushButton::clicked, this, [=](){
        QObject *rootObject = mapWidget->rootObject();
        if (rootObject) {
            QMetaObject::invokeMethod(rootObject, "openRouteManager");
        }
    });
}

void MainWindow::setCurrentUser(const QString &username) {
    if (myBridge) {
        myBridge->setCurrentUsername(username);
    }
}

void MainWindow::onManualBtnClicked() {
    if (!manualWindow) {
        manualWindow = new QWidget(nullptr, Qt::Window | Qt::WindowStaysOnTopHint);
        manualWindow->setWindowTitle("手动遥控终端");
        manualWindow->setFixedSize(560, 380);
        manualWindow->setStyleSheet("background-color: #F5F5F5;");

        QHBoxLayout *hBox = new QHBoxLayout(manualWindow);
        QString s = "QPushButton { background: #FFFFFF; border: 2px solid #CCC; border-radius: 35px; min-width: 70px; min-height: 70px; font-weight: bold; }";

        QGroupBox *lG = new QGroupBox("左手控制 (WSAD)", manualWindow);
        QGridLayout *lGrid = new QGridLayout(lG);

        auto addBtn = [&](QString t, int r, int c, QGridLayout* g) {
            QPushButton *b = new QPushButton(t, manualWindow);
            b->setFocusPolicy(Qt::NoFocus);
            b->setStyleSheet(s);
            g->addWidget(b, r, c);
        };

        addBtn("W\n上升", 0, 1, lGrid); addBtn("A\n左转", 1, 0, lGrid);
        addBtn("D\n右转", 1, 2, lGrid); addBtn("S\n下降", 2, 1, lGrid);

        QGroupBox *rG = new QGroupBox("右手控制 (方向键)", manualWindow);
        QGridLayout *rGrid = new QGridLayout(rG);

        addBtn("↑\n前进", 0, 1, rGrid); addBtn("←\n左移", 1, 0, rGrid);
        addBtn("→\n右移", 1, 2, rGrid); addBtn("↓\n后退", 2, 1, rGrid);

        hBox->addWidget(lG); hBox->addWidget(rG);
    }
    manualWindow->show();
    m_isManualActive = true;
}

bool MainWindow::eventFilter(QObject *obj, QEvent *event) {
    if (m_isManualActive && (event->type() == QEvent::KeyPress || event->type() == QEvent::KeyRelease)) {
        QKeyEvent *ke = static_cast<QKeyEvent *>(event);
        if (event->type() == QEvent::KeyPress && !ke->isAutoRepeat()) {
            m_pressedKeys.insert(ke->key());
        }
        else if (event->type() == QEvent::KeyRelease && !ke->isAutoRepeat()) {
            m_pressedKeys.remove(ke->key());
        }
        return false;
    }
    return QMainWindow::eventFilter(obj, event);
}

void MainWindow::processControlLoop() {
    if (!myBridge->isConnected() || !m_isManualActive) return;
    if (manualWindow && !manualWindow->isVisible()) {
        m_isManualActive = false;
        m_pressedKeys.clear();
        return;
    }
    if (m_pressedKeys.isEmpty()) return;

    const double stepAlt = 0.5;
    const double stepYaw = 4.0;
    const double stepMove = 0.6;

    if (m_pressedKeys.contains(Qt::Key_W)) myBridge->manualAltitude(stepAlt);
    if (m_pressedKeys.contains(Qt::Key_S)) myBridge->manualAltitude(-stepAlt);
    if (m_pressedKeys.contains(Qt::Key_A)) myBridge->manualYaw(-stepYaw);
    if (m_pressedKeys.contains(Qt::Key_D)) myBridge->manualYaw(stepYaw);

    if (m_pressedKeys.contains(Qt::Key_Up))    myBridge->manualSpeed(stepMove);
    if (m_pressedKeys.contains(Qt::Key_Down))  myBridge->manualSpeed(-stepMove);
    if (m_pressedKeys.contains(Qt::Key_Left))  myBridge->manualSlide(-stepMove);
    if (m_pressedKeys.contains(Qt::Key_Right)) myBridge->manualSlide(stepMove);
}

MainWindow::~MainWindow() {
    if(manualWindow) manualWindow->deleteLater();
}

void MainWindow::resizeEvent(QResizeEvent *e) { QMainWindow::resizeEvent(e); }
void MainWindow::keyPressEvent(QKeyEvent *e) { QMainWindow::keyPressEvent(e); }
void MainWindow::keyReleaseEvent(QKeyEvent *e) { QMainWindow::keyReleaseEvent(e); }
