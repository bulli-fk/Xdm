#include "mainwindow.h"
#include "logindialog.h"
#include "adminmainwindow.h"
#include <QApplication>
#include <QSslSocket> // <--- 记得加这个头文件
#include <QDebug>     // <--- 还有这个

int main(int argc, char *argv[])
{
    QApplication a(argc, argv);
    
    // --- 【测谎仪代码开始】 ---
        qDebug() << "================ SSL CHECK ================";
        qDebug() << "Support SSL: " << QSslSocket::supportsSsl();
        qDebug() << "Build Version:" << QSslSocket::sslLibraryBuildVersionString();
        qDebug() << "Loaded Version:" << QSslSocket::sslLibraryVersionString();
        qDebug() << "===========================================";
     // --- 【测谎仪代码结束】 ---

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
