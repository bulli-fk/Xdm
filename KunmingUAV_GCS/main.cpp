#include "mainwindow.h"
#include "logindialog.h"
#include "adminmainwindow.h"
#include <QApplication>
#include <QSslSocket>
#include <QDebug>

int main(int argc, char *argv[])
{
    // 启用高分屏支持（可选，建议加上防止界面过小）
    QApplication::setAttribute(Qt::AA_EnableHighDpiScaling);

    QApplication a(argc, argv);

    // =========================================================================
    // 【核心修复】设置组织名和应用名
    // 没有这三行，QML 中的 Settings 无法在硬盘上创建文件，导致数据丢失
    // =========================================================================
    a.setOrganizationName("KunmingUAV");        // 组织名称 (可以是您的项目组名)
    a.setOrganizationDomain("kunminguav.com");  // 组织域名
    a.setApplicationName("KunmingUAV_GCS");     // 应用程序名称
    // =========================================================================

    // --- 【测谎仪代码】 ---
    qDebug() << "================ SSL CHECK ================";
    qDebug() << "Support SSL: " << QSslSocket::supportsSsl();
    qDebug() << "Build Version:" << QSslSocket::sslLibraryBuildVersionString();
    qDebug() << "Loaded Version:" << QSslSocket::sslLibraryVersionString();
    qDebug() << "===========================================";

    LoginDialog loginDialog;
    if (loginDialog.exec() != QDialog::Accepted) {
        return 0;
    }

    if (loginDialog.isAdmin()) {
        // 管理员登录
        AdminMainWindow adminWindow;
        adminWindow.show();
        return a.exec();
    } else {
        // 普通用户登录
        MainWindow w;

        // 【注意】如果您需要"不同用户看不同航线"的功能，
        // 必须保留这行代码将用户名传给主窗口
        // (前提是您的 LoginDialog 已经按照之前的步骤添加了 getUsername 函数)
        w.setCurrentUser(loginDialog.getUsername());

        w.show();
        return a.exec();
    }
}
