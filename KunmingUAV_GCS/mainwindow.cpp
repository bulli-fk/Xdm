#include "mainwindow.h"

MainWindow::MainWindow(QWidget *parent)
    : QMainWindow(parent)
{
    // 1. 窗口基本属性
    setWindowTitle("Kunming UAV GCS");
    resize(1280, 800);
    setStyleSheet("background-color: #2d2d2d;"); // 备用背景色

    // 2. 创建中心部件
    centralWidget = new QWidget(this);
    setCentralWidget(centralWidget);

    // 【核心修改】使用网格布局来实现“图层叠加”效果
    QGridLayout *overlapLayout = new QGridLayout(centralWidget);
    overlapLayout->setContentsMargins(0, 0, 0, 0);
    overlapLayout->setSpacing(0);

    // --- 第一层：地图 (背景层) ---
    mapWidget = new QQuickWidget(this);
    // 确保这里的路径是对的！之前提到的 file:./offline_map.png
    // 如果 QML 里已经是 file: 加载，这里保持 qrc:/map.qml 即可
    mapWidget->setSource(QUrl("qrc:/map.qml"));
    mapWidget->setResizeMode(QQuickWidget::SizeRootObjectToView);
    mapWidget->setStyleSheet("background: transparent;");

    // 把地图放在 (0,0) 位置
    overlapLayout->addWidget(mapWidget, 0, 0);

    // --- 第二层：UI 界面 (悬浮层) ---
    // 创建一个透明的容器来装所有的按钮和状态栏
    QWidget *uiContainer = new QWidget(this);
    uiContainer->setStyleSheet("background: transparent;"); // 关键：容器本身透明
    // 把 UI 容器也放在 (0,0) 位置，这样它就盖在了地图上面！
    overlapLayout->addWidget(uiContainer, 0, 0);


    // ==========================================
    // 下面的代码是将原来的 UI 布局装进 uiContainer 里
    // ==========================================

    QVBoxLayout *uiLayout = new QVBoxLayout(uiContainer);
    uiLayout->setContentsMargins(0, 0, 0, 0);
    uiLayout->setSpacing(0);

    // 1. 顶部状态栏
    topBar = new QFrame(this);
    topBar->setFixedHeight(50);
    // 半透明黑色背景，让文字看不清时能衬托一下
    topBar->setStyleSheet("background-color: rgba(0, 0, 0, 180); border-bottom-left-radius: 10px; border-bottom-right-radius: 10px;");

    QHBoxLayout *topBarLayout = new QHBoxLayout(topBar);
    topBarLayout->setContentsMargins(15, 0, 15, 0);

    titleLabel = new QLabel("Kunming UAV GCS", this);
    titleLabel->setStyleSheet("color: white; font-size: 18px; font-weight: bold; font-family: 'Arial';");
    topBarLayout->addWidget(titleLabel);

    topBarLayout->addStretch(1); // 弹簧

    // 状态指示器 (文字版，防止图标没加载看起来丑)
    QLabel *statusInfo = new QLabel("BAT: 98% | GPS: 12 | 4G: STRONG | MODE: LOITER", this);
    statusInfo->setStyleSheet("color: #00FF00; font-weight: bold;");
    topBarLayout->addWidget(statusInfo);

    uiLayout->addWidget(topBar); // 添加到 UI 布局顶部

    // 2. 中间区域 (左侧边栏 + 空白)
    QHBoxLayout *centerAreaLayout = new QHBoxLayout();
    centerAreaLayout->setContentsMargins(15, 15, 15, 15);

    // 左侧边栏
    sideBar = new QFrame(this);
    sideBar->setFixedWidth(120);
    sideBar->setStyleSheet("background-color: rgba(0, 0, 0, 150); border-radius: 8px;");

    QVBoxLayout *sideBtnLayout = new QVBoxLayout(sideBar);
    sideBtnLayout->setSpacing(15);
    sideBtnLayout->setContentsMargins(10, 20, 10, 20);

    // 辅助函数：快速创建好看的按钮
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
    sideBtnLayout->addStretch(1); // 按钮向上顶

    centerAreaLayout->addWidget(sideBar);
    centerAreaLayout->addStretch(1); // 右边是空的，留给看地图

    uiLayout->addLayout(centerAreaLayout); // 添加到 UI 布局中间

    // 3. 底部仪表盘区域
    QHBoxLayout *bottomAreaLayout = new QHBoxLayout();
    bottomAreaLayout->setContentsMargins(15, 0, 15, 15);

    dashboard = new QFrame(this);
    dashboard->setFixedSize(350, 100);
    dashboard->setStyleSheet("background-color: rgba(0, 0, 0, 180); border-radius: 8px; border: 1px solid rgba(255,255,255,30);");

    QHBoxLayout *dashLayout = new QHBoxLayout(dashboard);

    // 仪表盘数据样式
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

        vl->addWidget(l1);
        vl->addWidget(l2);
        vl->addWidget(l3);
        return fr;
    };

    dashLayout->addWidget(createDashItem("ALTITUDE", "120.5", "m"));
    dashLayout->addWidget(createDashItem("SPEED", "15.2", "m/s"));
    dashLayout->addWidget(createDashItem("DISTANCE", "3.4", "km"));

    bottomAreaLayout->addWidget(dashboard);
    bottomAreaLayout->addStretch(1); // 靠左显示

    uiLayout->addLayout(bottomAreaLayout); // 添加到 UI 布局底部
}

MainWindow::~MainWindow()
{
}

void MainWindow::resizeEvent(QResizeEvent *event)
{
    QMainWindow::resizeEvent(event);
}
