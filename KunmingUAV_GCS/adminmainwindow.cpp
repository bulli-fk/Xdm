#include "adminmainwindow.h"
#include "databasemanager.h"
#include <QMessageBox>
#include <QInputDialog>
#include <QSqlError>
#include <QDebug>

AdminMainWindow::AdminMainWindow(QWidget *parent) : QMainWindow(parent)
{
    setupUI();
    setupDatabaseModel();
}

AdminMainWindow::~AdminMainWindow()
{
}

void AdminMainWindow::setupUI()
{
    // 设置窗口标题
    setWindowTitle("管理员界面 - 用户管理");
    
    // 创建中心部件
    QWidget *centralWidget = new QWidget(this);
    setCentralWidget(centralWidget);
    
    // 创建主布局
    QVBoxLayout *mainLayout = new QVBoxLayout(centralWidget);
    
    // 创建标题标签
    QLabel *titleLabel = new QLabel("用户管理", this);
    titleLabel->setStyleSheet("font-size: 24px; font-weight: bold;");
    titleLabel->setAlignment(Qt::AlignCenter);
    mainLayout->addWidget(titleLabel);
    
    // 创建用户表格视图
    userTableView = new QTableView(this);
    userTableView->setEditTriggers(QAbstractItemView::NoEditTriggers); // 禁止直接编辑
    userTableView->setSelectionMode(QAbstractItemView::SingleSelection); // 单选
    userTableView->setSelectionBehavior(QAbstractItemView::SelectRows); // 选择整行
    mainLayout->addWidget(userTableView);
    
    // 创建按钮布局
    QHBoxLayout *buttonLayout = new QHBoxLayout();
    
    // 创建功能按钮
    addButton = new QPushButton("添加用户", this);
    editButton = new QPushButton("编辑用户", this);
    deleteButton = new QPushButton("删除用户", this);
    refreshButton = new QPushButton("刷新", this);
    logoutButton = new QPushButton("注销", this);
    exitButton = new QPushButton("退出", this);
    
    // 设置按钮样式
    QString buttonStyle = "QPushButton { padding: 8px 16px; font-size: 14px; }";
    addButton->setStyleSheet(buttonStyle);
    editButton->setStyleSheet(buttonStyle);
    deleteButton->setStyleSheet(buttonStyle);
    refreshButton->setStyleSheet(buttonStyle);
    logoutButton->setStyleSheet(buttonStyle);
    exitButton->setStyleSheet(buttonStyle);
    
    // 添加按钮到布局
    buttonLayout->addWidget(addButton);
    buttonLayout->addWidget(editButton);
    buttonLayout->addWidget(deleteButton);
    buttonLayout->addWidget(refreshButton);
    buttonLayout->addStretch();
    buttonLayout->addWidget(logoutButton);
    buttonLayout->addWidget(exitButton);
    
    mainLayout->addLayout(buttonLayout);
    
    // 连接信号和槽
    connect(addButton, &QPushButton::clicked, this, &AdminMainWindow::onAddUser);
    connect(editButton, &QPushButton::clicked, this, &AdminMainWindow::onEditUser);
    connect(deleteButton, &QPushButton::clicked, this, &AdminMainWindow::onDeleteUser);
    connect(refreshButton, &QPushButton::clicked, this, &AdminMainWindow::onRefreshTable);
    connect(logoutButton, &QPushButton::clicked, this, &AdminMainWindow::onLogout);
    connect(exitButton, &QPushButton::clicked, this, &AdminMainWindow::onExit);
    
    // 设置窗口大小
    setMinimumSize(800, 600);
}

void AdminMainWindow::setupDatabaseModel()
{
    // 创建数据库模型
    userTableModel = new QSqlTableModel(this, DatabaseManager::getInstance()->getDatabase());
    
    // 设置模型的表
    userTableModel->setTable("users");
    
    // 设置表头
    userTableModel->setHeaderData(0, Qt::Horizontal, "ID");
    userTableModel->setHeaderData(1, Qt::Horizontal, "用户名");
    userTableModel->setHeaderData(2, Qt::Horizontal, "密码");
    userTableModel->setHeaderData(3, Qt::Horizontal, "角色");
    
    // 选择所有数据
    if (!userTableModel->select()) {
        QMessageBox::critical(this, "错误", "无法加载用户数据: " + userTableModel->lastError().text());
        qDebug() << "Database error:" << userTableModel->lastError().text();
        return;
    }
    
    // 将模型设置到表格视图
    userTableView->setModel(userTableModel);
    
    // 隐藏密码列（可选）
    // userTableView->hideColumn(2);
}

void AdminMainWindow::onAddUser()
{
    // 简单的添加用户实现
    QString username = QInputDialog::getText(this, "添加用户", "请输入用户名:");
    if (username.isEmpty()) {
        return;
    }
    
    QString password = QInputDialog::getText(this, "添加用户", "请输入密码:", QLineEdit::Password);
    if (password.isEmpty()) {
        return;
    }
    
    // 使用DatabaseManager注册新用户
    if (DatabaseManager::getInstance()->registerUser(username, password, false)) {
        QMessageBox::information(this, "成功", "用户添加成功");
        onRefreshTable();
    } else {
        QMessageBox::critical(this, "错误", "用户添加失败: " + DatabaseManager::getInstance()->getLastError());
    }
}

void AdminMainWindow::onEditUser()
{
    // 获取选中的行
    QModelIndexList selectedRows = userTableView->selectionModel()->selectedRows();
    if (selectedRows.isEmpty()) {
        QMessageBox::warning(this, "警告", "请先选择要编辑的用户");
        return;
    }
    
    QModelIndex index = selectedRows.first();
    int userId = userTableModel->data(userTableModel->index(index.row(), 0)).toInt();
    QString username = userTableModel->data(userTableModel->index(index.row(), 1)).toString();
    
    // 简单的编辑用户实现
    QString newUsername = QInputDialog::getText(this, "编辑用户", "请输入新用户名:", QLineEdit::Normal, username);
    if (newUsername.isEmpty()) {
        return;
    }
    
    QString newPassword = QInputDialog::getText(this, "编辑用户", "请输入新密码 (留空则不修改):", QLineEdit::Password);
    
    // 这里应该实现编辑用户的逻辑
    // 为了简化，我们只更新用户名
    QSqlQuery query;
    query.prepare("UPDATE users SET username = :username WHERE id = :id");
    query.bindValue(":username", newUsername);
    query.bindValue(":id", userId);
    
    if (query.exec()) {
        if (newPassword.isEmpty()) {
            QMessageBox::information(this, "成功", "用户信息更新成功");
        } else {
            // 更新密码
            query.prepare("UPDATE users SET password = :password WHERE id = :id");
            query.bindValue(":password", newPassword);
            query.bindValue(":id", userId);
            
            if (query.exec()) {
                QMessageBox::information(this, "成功", "用户信息更新成功");
            } else {
                QMessageBox::warning(this, "警告", "用户名更新成功，但密码更新失败: " + query.lastError().text());
            }
        }
        onRefreshTable();
    } else {
        QMessageBox::critical(this, "错误", "用户更新失败: " + query.lastError().text());
    }
}

void AdminMainWindow::onDeleteUser()
{
    // 获取选中的行
    QModelIndexList selectedRows = userTableView->selectionModel()->selectedRows();
    if (selectedRows.isEmpty()) {
        QMessageBox::warning(this, "警告", "请先选择要删除的用户");
        return;
    }
    
    QModelIndex index = selectedRows.first();
    int userId = userTableModel->data(userTableModel->index(index.row(), 0)).toInt();
    QString username = userTableModel->data(userTableModel->index(index.row(), 1)).toString();
    
    // 确认删除
    if (QMessageBox::question(this, "确认", QString("确定要删除用户 '%1' 吗?").arg(username)) != QMessageBox::Yes) {
        return;
    }
    
    // 删除用户
    QSqlQuery query;
    query.prepare("DELETE FROM users WHERE id = :id");
    query.bindValue(":id", userId);
    
    if (query.exec()) {
        QMessageBox::information(this, "成功", "用户删除成功");
        onRefreshTable();
    } else {
        QMessageBox::critical(this, "错误", "用户删除失败: " + query.lastError().text());
    }
}

void AdminMainWindow::onRefreshTable()
{
    // 重新加载数据
    if (!userTableModel->select()) {
        QMessageBox::critical(this, "错误", "无法刷新用户数据: " + userTableModel->lastError().text());
        return;
    }
}

void AdminMainWindow::onLogout()
{
    // 注销并关闭窗口
    close();
}

void AdminMainWindow::onExit()
{
    // 退出应用
    QApplication::quit();
}
