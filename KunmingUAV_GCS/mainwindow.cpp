#include "mainwindow.h"

MainWindow::MainWindow(QWidget *parent)
    : QMainWindow(parent)
{
    // 1. 窗口基本属性
    setWindowTitle("Kunming UAV GCS");
    resize(1280, 800);
    setStyleSheet("background-color: #2d2d2d;");

    // 2. 创建中心部件
    centralWidget = new QWidget(this);
    setCentralWidget(centralWidget);

    // 使用网格布局实现“层叠”
    QGridLayout *overlapLayout = new QGridLayout(centralWidget);
    overlapLayout->setContentsMargins(0, 0, 0, 0);
    overlapLayout->setSpacing(0);

    // --- 第一层：地图 (铺满全屏) ---
    mapWidget = new QQuickWidget(this);

    // ✅ 路径保持你刚才成功的那个！(如果有变动请自行修正)
    // 务必确认路径里没有中文，且全是正斜杠 /
    QUrl mapUrl = QUrl::fromLocalFile("D:/DMZbysj/dmzbysj/KunmingUAV_GCS/map.qml");
    // 如果上面的路径不对，试试这个备用路径:
    // QUrl mapUrl = QUrl::fromLocalFile("D:/DMZbysj/dmzbysj/build-KunmingUAV_GCS-Desktop_Qt_5_14_2_MinGW_64_bit-Debug/debug/offline_map.png");

    mapWidget->setSource(mapUrl);
    mapWidget->setResizeMode(QQuickWidget::SizeRootObjectToView);
    mapWidget->setStyleSheet("background: transparent;");

    // 🔴 关键点1：把地图加到 (0,0) 位置，作为背景
    overlapLayout->addWidget(mapWidget, 0, 0);

    // ==========================================
    // 🔴 关键点2：不再使用 uiContainer (隐形墙)
    // 我们直接把按钮条加到 overlapLayout 里，做成“悬浮件”
    // ==========================================

    // --- 1. 顶部状态栏 (悬浮在顶部) ---
    topBar = new QFrame(this);
    topBar->setFixedHeight(50);
    topBar->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Fixed); // 宽度撑开
    topBar->setStyleSheet("background-color: rgba(0, 0, 0, 180); border-bottom-left-radius: 10px; border-bottom-right-radius: 10px;");

    QHBoxLayout *topBarLayout = new QHBoxLayout(topBar);
    topBarLayout->setContentsMargins(15, 0, 15, 0);

    titleLabel = new QLabel("Kunming UAV GCS", this);
    titleLabel->setStyleSheet("color: white; font-size: 18px; font-weight: bold; font-family: 'Arial';");
    topBarLayout->addWidget(titleLabel);

    topBarLayout->addStretch(1); // 弹簧把字顶开

    QLabel *statusInfo = new QLabel("BAT: 98% | GPS: 12 | 4G: STRONG | MODE: LOITER", this);
    statusInfo->setStyleSheet("color: #00FF00; font-weight: bold;");
    topBarLayout->addWidget(statusInfo);

    // 🔴 把 TopBar 加到布局 (0,0) 位置，并设置为【顶端对齐】
    // 这样它只占上面一点点空间，下面的空间是空的，鼠标可以穿透！
    overlapLayout->addWidget(topBar, 0, 0, Qt::AlignTop);


    // --- 2. 左侧按钮栏 (悬浮在左侧) ---
    sideBar = new QFrame(this);
    sideBar->setFixedWidth(120);
    // 让它高度自适应内容，不要撑满全屏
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

    // 🔴 把 SideBar 加到布局 (0,0) 位置，并设置为【左侧对齐】
    // 为了不挡住左上角的TopBar，我们可以给它加一点 Margin，或者靠中间一点
    overlapLayout->addWidget(sideBar, 0, 0, Qt::AlignLeft | Qt::AlignVCenter);


    // --- 3. 底部仪表盘 (悬浮在底部) ---
    dashboard = new QFrame(this);
    dashboard->setFixedSize(350, 100);
    dashboard->setStyleSheet("background-color: rgba(0, 0, 0, 180); border-radius: 8px; border: 1px solid rgba(255,255,255,30);");

    QHBoxLayout *dashLayout = new QHBoxLayout(dashboard);

    auto createDashItem = [this](const QString &title, const QString &val, const QString &unit) -> QFrame* {
        QFrame *fr = new QFrame(this);
        QVBoxLayout *vl = new QVBoxLayout(fr);
        vl->setSpacing(2);
        vl->setContentsMargins(0,5,0,5);

        QLabel *l1 = new QLabel(title, fr);
        l1->setAlignment(Qt::AlignCenter);
        l1->setStyleSheet("color: #aaa; font-size: 12px;");
        QLabel *l2 = new QLabel(val, fr);
        l2->setAlignment(Qt::AlignCenter);
        l2->setStyleSheet("color: white; font-size: 20px; font-weight: bold;");
        QLabel *l3 = new QLabel(unit, fr);
        l3->setAlignment(Qt::AlignCenter);
        l3->setStyleSheet("color: #aaa; font-size: 10px;");
        vl->addWidget(l1); vl->addWidget(l2); vl->addWidget(l3);
        return fr;
    };

    dashLayout->addWidget(createDashItem("ALTITUDE", "120.5", "m"));
    dashLayout->addWidget(createDashItem("SPEED", "15.2", "m/s"));
    dashLayout->addWidget(createDashItem("DISTANCE", "3.4", "km"));

    // 🔴 把 Dashboard 加到布局 (0,0) 位置，并设置为【底部左侧对齐】
    // 为了不贴边太紧，可以给它单独加点 Margin
    dashboard->setContentsMargins(20,0,0,20); // 这行可能不生效，主要靠布局
    overlapLayout->addWidget(dashboard, 0, 0, Qt::AlignBottom | Qt::AlignLeft);

    // 给仪表盘一点边距
    overlapLayout->setContentsMargins(20, 20, 20, 20);
}

MainWindow::~MainWindow()
{
}

void MainWindow::resizeEvent(QResizeEvent *event)
{
    QMainWindow::resizeEvent(event);
}
