#ifndef LOGINDIALOG_H
#define LOGINDIALOG_H

#include <QDialog>

namespace Ui {
class LoginDialog;
}

class LoginDialog : public QDialog
{
    Q_OBJECT

public:
    explicit LoginDialog(QWidget *parent = nullptr);
    ~LoginDialog();

private slots:
    void on_loginButton_clicked();
    void on_cancelButton_clicked();
    void showRegisterDialog(); // 手动定义的注册窗口显示函数

private:
    Ui::LoginDialog *ui;
    void setupStyle();
    bool isRegisterDialogShown; // 防止重复显示注册窗口的标志位
};

#endif // LOGINDIALOG_H