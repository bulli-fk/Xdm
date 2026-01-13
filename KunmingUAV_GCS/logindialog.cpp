#include "logindialog.h"
#include "ui_logindialog.h"
#include "databasemanager.h"
#include "registerdialog.h"
#include <QMessageBox>
#include <QString>
#include <QDebug>
#include <QRadioButton>
#include <QButtonGroup>
#include <QLayout>

LoginDialog::LoginDialog(QWidget *parent) :
    QDialog(parent),
    ui(new Ui::LoginDialog),
    isRegisterDialogShown(false),
    adminLogin(false)
{
    ui->setupUi(this);
    setupStyle();
    
    // 防止注册按钮自动重复触发点击事件
    ui->registerButton->setAutoRepeat(false);
    ui->registerButton->setAutoRepeatDelay(1000);
    ui->registerButton->setAutoRepeatInterval(1000);
    
    // 手动连接注册按钮的点击信号到槽函数
    // 由于我们已经修改了槽函数名称，所以需要手动连接
    connect(ui->registerButton, &QPushButton::clicked, this, &LoginDialog::showRegisterDialog);
    
    // 添加用户类型选择单选框
    QRadioButton *userRadioBtn = new QRadioButton("普通用户", this);
    QRadioButton *adminRadioBtn = new QRadioButton("管理员", this);
    
    // 创建一个按钮组，确保只能选择其中一个选项
    QButtonGroup *userTypeGroup = new QButtonGroup(this);
    userTypeGroup->addButton(userRadioBtn);
    userTypeGroup->addButton(adminRadioBtn);
    
    // 默认选择普通用户
    userRadioBtn->setChecked(true);
    
    // 设置单选框的名称，方便后续通过findChild查找
    userRadioBtn->setObjectName("userRadioBtn");
    adminRadioBtn->setObjectName("adminRadioBtn");
    
    // 设置单选框的样式，确保可见性
    userRadioBtn->setStyleSheet("color: white;");
    adminRadioBtn->setStyleSheet("color: white;");
    
    // 将单选框添加到布局中
    // 查找登录按钮所在的布局容器
    QWidget *containerWidget = ui->loginButton->parentWidget();
    if (containerWidget) {
        QLayout *containerLayout = containerWidget->layout();
        if (containerLayout) {
            qDebug() << "LoginDialog layout type:" << containerLayout->metaObject()->className();
            
            // 创建一个水平布局来容纳单选框
            QHBoxLayout *radioLayout = new QHBoxLayout();
            QLabel *typeLabel = new QLabel("用户类型：", this);
            typeLabel->setStyleSheet("color: white;");
            radioLayout->addWidget(typeLabel);
            radioLayout->addWidget(userRadioBtn);
            radioLayout->addWidget(adminRadioBtn);
            radioLayout->addStretch();
            
            // 将单选框布局添加到容器布局中
            // 如果是垂直布局，尝试插入到密码输入框和登录按钮之间
            if (QVBoxLayout *vLayout = qobject_cast<QVBoxLayout*>(containerLayout)) {
                int loginButtonIndex = vLayout->indexOf(ui->loginButton);
                if (loginButtonIndex != -1) {
                    vLayout->insertLayout(loginButtonIndex, radioLayout);
                } else {
                    // 如果找不到登录按钮的位置，直接添加到布局末尾
                    vLayout->addLayout(radioLayout);
                }
            } else {
                // 如果不是垂直布局，尝试转换为其他具体布局类型
                if (QHBoxLayout *hLayout = qobject_cast<QHBoxLayout*>(containerLayout)) {
                    hLayout->addLayout(radioLayout);
                } else if (QGridLayout *gridLayout = qobject_cast<QGridLayout*>(containerLayout)) {
                    // 在网格布局中添加一行
                    int rowCount = gridLayout->rowCount();
                    gridLayout->addWidget(typeLabel, rowCount, 0);
                    gridLayout->addWidget(userRadioBtn, rowCount, 1);
                    gridLayout->addWidget(adminRadioBtn, rowCount, 2);
                } else {
                    // 如果是其他布局类型，直接将单选框控件添加到布局中
                    containerLayout->addWidget(typeLabel);
                    containerLayout->addWidget(userRadioBtn);
                    containerLayout->addWidget(adminRadioBtn);
                }
            }
            
            qDebug() << "LoginDialog: Radio buttons added successfully";
        } else {
            qDebug() << "LoginDialog: Container widget has no layout";
            // 如果容器没有布局，创建一个垂直布局并添加所有控件
            QVBoxLayout *newLayout = new QVBoxLayout(containerWidget);
            newLayout->addWidget(ui->usernameEdit->parentWidget()); // 添加用户名输入框所在的布局
            newLayout->addWidget(ui->passwordEdit->parentWidget()); // 添加密码输入框所在的布局
            
            // 创建单选框布局
            QHBoxLayout *radioLayout = new QHBoxLayout();
            QLabel *typeLabel = new QLabel("用户类型：", this);
            typeLabel->setStyleSheet("color: white;");
            radioLayout->addWidget(typeLabel);
            radioLayout->addWidget(userRadioBtn);
            radioLayout->addWidget(adminRadioBtn);
            radioLayout->addStretch();
            
            newLayout->addLayout(radioLayout);
            newLayout->addWidget(ui->loginButton);
            newLayout->addWidget(ui->registerButton);
            newLayout->addWidget(ui->cancelButton);
        }
    } else {
        qDebug() << "LoginDialog: Cannot find container widget for login button";
    }
}

LoginDialog::~LoginDialog()
{
    delete ui;
}

void LoginDialog::on_loginButton_clicked()
{
    QString username = ui->usernameEdit->text();
    QString password = ui->passwordEdit->text();
    
    if (username.isEmpty() || password.isEmpty()) {
        QMessageBox::warning(this, "警告", "用户名和密码不能为空");
        return;
    }
    
    // 获取用户类型选择
    bool isAdmin = false;
    QRadioButton *adminRadioBtn = findChild<QRadioButton*>("adminRadioBtn");
    if (adminRadioBtn && adminRadioBtn->isChecked()) {
        isAdmin = true;
    }
    
    DatabaseManager *dbManager = DatabaseManager::getInstance();
    if (dbManager->loginUser(username, password, isAdmin)) {
        // 登录成功，保存用户类型
        this->adminLogin = isAdmin;
        accept();
    } else {
        QString errorMsg = dbManager->getLastError();
        if (errorMsg.isEmpty()) {
            errorMsg = "用户名或密码错误";
        } else if (errorMsg.contains("ODBC", Qt::CaseInsensitive) || errorMsg.contains("Driver", Qt::CaseInsensitive)) {
            // 如果是ODBC驱动相关错误，添加安装提示
            errorMsg += "\n\n请确保已安装MySQL ODBC驱动（建议MySQL ODBC 8.0版本）";
        }
        QMessageBox::warning(this, "登录失败", errorMsg);
        ui->passwordEdit->clear();
        ui->passwordEdit->setFocus();
    }
}

void LoginDialog::on_cancelButton_clicked()
{
    reject();
}

void LoginDialog::showRegisterDialog()
{
    // 检查是否已经显示注册窗口，如果是则直接返回
    if (isRegisterDialogShown) {
        qDebug() << "Register dialog is already shown, ignoring duplicate click!";
        return;
    }
    
    // 设置注册窗口显示标志位
    isRegisterDialogShown = true;
    
    RegisterDialog registerDialog(this);
    if (registerDialog.exec() == QDialog::Accepted) {
        // 注册成功，自动填入用户名
        ui->usernameEdit->setText(registerDialog.getUsername());
        ui->passwordEdit->setFocus();
    }
    
    // 重置注册窗口显示标志位
    isRegisterDialogShown = false;
}

bool LoginDialog::isAdmin() const
{
    return adminLogin;
}

void LoginDialog::setupStyle()
{
    QString style = R"(
        QDialog {
            background-color: #1a1a2e;
            border: 2px solid #0f3460;
            border-radius: 10px;
        }
        
        QLabel {
            color: #ffffff;
            font-size: 14px;
        }
        
        QLineEdit {
            background-color: #16213e;
            color: #ffffff;
            border: 1px solid #0f3460;
            border-radius: 5px;
            padding: 8px;
            font-size: 14px;
        }
        
        QLineEdit:focus {
            border: 1px solid #4facfe;
            background-color: #1e293b;
        }
        
        QPushButton {
            background-color: #0f3460;
            color: #ffffff;
            border: none;
            border-radius: 5px;
            padding: 10px 20px;
            font-size: 14px;
            font-weight: bold;
        }
        
        QPushButton:hover {
            background-color: #16213e;
        }
        
        QPushButton:pressed {
            background-color: #0a192f;
        }
        
        #loginButton {
            background-color: #4facfe;
            background-image: linear-gradient(45deg, #4facfe 0%, #00f2fe 100%);
        }
        
        #loginButton:hover {
            opacity: 0.9;
        }
        
        #loginButton:pressed {
            opacity: 0.8;
        }
    )";
    
    setStyleSheet(style);
}