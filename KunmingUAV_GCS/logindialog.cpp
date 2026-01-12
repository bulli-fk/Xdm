#include "logindialog.h"
#include "ui_logindialog.h"
#include "databasemanager.h"
#include "registerdialog.h"
#include <QMessageBox>
#include <QString>
#include <QDebug>

LoginDialog::LoginDialog(QWidget *parent) :
    QDialog(parent),
    ui(new Ui::LoginDialog),
    isRegisterDialogShown(false)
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
    
    DatabaseManager *dbManager = DatabaseManager::getInstance();
    if (dbManager->loginUser(username, password)) {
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