#include "registerdialog.h"
#include "ui_registerdialog.h"
#include "databasemanager.h"
#include <QMessageBox>
#include <QString>
#include <QDebug>
#include <QCloseEvent>
#include <QRadioButton>
#include <QButtonGroup>
#include <QLayout>

RegisterDialog::RegisterDialog(QWidget *parent) :
    QDialog(parent),
    ui(new Ui::RegisterDialog),
    isRegistering(false)
{
    ui->setupUi(this);
    setupStyle();
    // 防止按钮自动重复触发点击事件
    ui->registerButton->setAutoRepeat(false);
    // 设置按钮点击策略，避免快速双击
    ui->registerButton->setAutoRepeatDelay(1000);
    ui->registerButton->setAutoRepeatInterval(1000);
    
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
    // 查找注册按钮所在的布局容器
    QWidget *containerWidget = ui->registerButton->parentWidget();
    if (containerWidget) {
        QLayout *containerLayout = containerWidget->layout();
        if (containerLayout) {
            qDebug() << "RegisterDialog layout type:" << containerLayout->metaObject()->className();
            
            // 创建一个水平布局来容纳单选框
            QHBoxLayout *radioLayout = new QHBoxLayout();
            QLabel *typeLabel = new QLabel("用户类型：", this);
            typeLabel->setStyleSheet("color: white;");
            radioLayout->addWidget(typeLabel);
            radioLayout->addWidget(userRadioBtn);
            radioLayout->addWidget(adminRadioBtn);
            radioLayout->addStretch();
            
            // 将单选框布局添加到容器布局中
            // 如果是垂直布局，尝试插入到确认密码输入框和注册按钮之间
            if (QVBoxLayout *vLayout = qobject_cast<QVBoxLayout*>(containerLayout)) {
                int registerButtonIndex = vLayout->indexOf(ui->registerButton);
                if (registerButtonIndex != -1) {
                    vLayout->insertLayout(registerButtonIndex, radioLayout);
                } else {
                    // 如果找不到注册按钮的位置，直接添加到布局末尾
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
            
            qDebug() << "RegisterDialog: Radio buttons added successfully";
        } else {
            qDebug() << "RegisterDialog: Container widget has no layout";
            // 如果容器没有布局，创建一个垂直布局并添加所有控件
            QVBoxLayout *newLayout = new QVBoxLayout(containerWidget);
            newLayout->addWidget(ui->usernameEdit->parentWidget()); // 添加用户名输入框所在的布局
            newLayout->addWidget(ui->passwordEdit->parentWidget()); // 添加密码输入框所在的布局
            newLayout->addWidget(ui->confirmPasswordEdit->parentWidget()); // 添加确认密码输入框所在的布局
            
            // 创建单选框布局
            QHBoxLayout *radioLayout = new QHBoxLayout();
            QLabel *typeLabel = new QLabel("用户类型：", this);
            typeLabel->setStyleSheet("color: white;");
            radioLayout->addWidget(typeLabel);
            radioLayout->addWidget(userRadioBtn);
            radioLayout->addWidget(adminRadioBtn);
            radioLayout->addStretch();
            
            newLayout->addLayout(radioLayout);
            newLayout->addWidget(ui->registerButton);
            newLayout->addWidget(ui->cancelButton);
        }
    } else {
        qDebug() << "RegisterDialog: Cannot find container widget for register button";
    }
}

RegisterDialog::~RegisterDialog()
{
    delete ui;
}

QString RegisterDialog::getUsername() const
{
    return registeredUsername;
}

void RegisterDialog::on_registerButton_clicked()
{
    // 检查是否正在注册，如果是则直接返回
    if (isRegistering) {
        qDebug() << "Registration already in progress, ignoring duplicate click!";
        return;
    }
    
    // 设置注册中标志位
    isRegistering = true;
    
    qDebug() << "Register button clicked!";
    
    // 禁用注册按钮，防止重复点击
    ui->registerButton->setEnabled(false);
    
    QString username = ui->usernameEdit->text();
    QString password = ui->passwordEdit->text();
    QString confirmPassword = ui->confirmPasswordEdit->text();
    
    if (username.isEmpty() || password.isEmpty()) {
        QMessageBox::warning(this, "警告", "用户名和密码不能为空");
        ui->registerButton->setEnabled(true); // 重新启用按钮
        isRegistering = false; // 重置注册标志位
        return;
    }
    
    if (password != confirmPassword) {
        QMessageBox::warning(this, "警告", "两次输入的密码不一致");
        ui->confirmPasswordEdit->clear();
        ui->confirmPasswordEdit->setFocus();
        ui->registerButton->setEnabled(true); // 重新启用按钮
        isRegistering = false; // 重置注册标志位
        return;
    }
    
    // 获取用户类型选择
    bool isAdmin = false;
    QRadioButton *adminRadioBtn = findChild<QRadioButton*>("adminRadioBtn");
    if (adminRadioBtn && adminRadioBtn->isChecked()) {
        isAdmin = true;
    }
    
    DatabaseManager *dbManager = DatabaseManager::getInstance();
    if (dbManager->registerUser(username, password, isAdmin)) {
        // 保存注册成功的用户名
        registeredUsername = username;
        
        // 再次禁用按钮，确保QMessageBox关闭后不会再次触发点击
        ui->registerButton->setEnabled(false);
        
        QMessageBox::information(this, "注册成功", "账号注册成功");
        // 注册成功后直接关闭对话框，不再重新启用按钮
        accept();
    } else {
        QString errorMsg = dbManager->getLastError();
        if (errorMsg.isEmpty()) {
            errorMsg = "注册失败，请检查用户名是否已存在或数据库连接是否正常";
        } else if (errorMsg.contains("ODBC", Qt::CaseInsensitive) || errorMsg.contains("Driver", Qt::CaseInsensitive)) {
            // 如果是ODBC驱动相关错误，添加安装提示
            errorMsg += "\n\n请确保已安装MySQL ODBC驱动（建议MySQL ODBC 8.0版本）";
        }
        QMessageBox::warning(this, "注册失败", errorMsg);
        
        // 如果是用户名已存在，清空所有输入框
        if (errorMsg == "Username already exists") {
            ui->usernameEdit->clear();
            ui->passwordEdit->clear();
            ui->confirmPasswordEdit->clear();
            ui->usernameEdit->setFocus();
        } else {
            // 其他错误，只清空密码相关的输入框
            ui->passwordEdit->clear();
            ui->confirmPasswordEdit->clear();
            ui->passwordEdit->setFocus();
        }
        
        ui->registerButton->setEnabled(true); // 重新启用按钮
        isRegistering = false; // 重置注册标志位
    }
}

void RegisterDialog::on_cancelButton_clicked()
{
    reject();
}

void RegisterDialog::closeEvent(QCloseEvent *event)
{
    // 调用基类的closeEvent处理
    QDialog::closeEvent(event);
    
    // 尝试获取父窗口（应该是LoginDialog）
    QWidget *parentWin = this->parentWidget();
    if (parentWin) {
        // 尝试将焦点设置到父窗口的用户名输入框
        // 注意：这里假设父窗口有一个名为usernameEdit的QLineEdit控件
        QLineEdit *usernameEdit = parentWin->findChild<QLineEdit*>("usernameEdit");
        if (usernameEdit) {
            usernameEdit->setFocus();
        }
    }
}

void RegisterDialog::setupStyle()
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
        
        #registerButton {
            background-color: #4facfe;
            background-image: linear-gradient(45deg, #4facfe 0%, #00f2fe 100%);
        }
        
        #registerButton:hover {
            opacity: 0.9;
        }
        
        #registerButton:pressed {
            opacity: 0.8;
        }
    )";
    
    setStyleSheet(style);
}