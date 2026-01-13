#include "mainwindow.h"
#include "logindialog.h"
#include "adminmainwindow.h"
#include <QApplication>

int main(int argc, char *argv[])
{
    QApplication a(argc, argv);
    
    LoginDialog loginDialog;
    if (loginDialog.exec() != QDialog::Accepted) {
        return 0;
    }
    
    if (loginDialog.isAdmin()) {
        // 管理员登录，显示管理员窗口
        AdminMainWindow adminWindow;
        adminWindow.show();
        return a.exec();
    } else {
        // 普通用户登录，显示普通用户窗口
        MainWindow w;
        w.show();
        return a.exec();
    }
}
