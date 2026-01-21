#ifndef LOGINDIALOG_H
#define LOGINDIALOG_H

#include <QDialog>
#include <QString> // 确保包含 QString

namespace Ui {
class LoginDialog;
}

class LoginDialog : public QDialog
{
    Q_OBJECT

public:
    explicit LoginDialog(QWidget *parent = nullptr);
    ~LoginDialog();
    bool isAdmin() const;

    // 【新增】获取当前登录成功的用户名
    QString getUsername() const;

private slots:
    void on_loginButton_clicked();
    void on_cancelButton_clicked();
    void showRegisterDialog(); // 手动定义的注册窗口显示函数

private:
    Ui::LoginDialog *ui;
    void setupStyle();
    bool isRegisterDialogShown; // 防止重复显示注册窗口的标志位
    bool adminLogin; // 记录用户是否以管理员身份登录

    // 【新增】存储当前用户名的变量
    QString m_currentUsername;
};

#endif // LOGINDIALOG_H
