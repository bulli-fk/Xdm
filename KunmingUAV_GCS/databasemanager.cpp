#include "databasemanager.h"
#include <QSqlError>
#include <QDebug>


DatabaseManager* DatabaseManager::instance = nullptr;

DatabaseManager::DatabaseManager(QObject *parent) : QObject(parent),
    isRegistering(false)
{
    initDatabase();
}

DatabaseManager::~DatabaseManager()
{
    if (db.isOpen()) {
        db.close();
    }
}

DatabaseManager* DatabaseManager::getInstance()
{
    if (!instance) {
        instance = new DatabaseManager();
    }
    return instance;
}

bool DatabaseManager::initDatabase()
{
    lastError.clear(); // 清除之前的错误信息
    
    // 1. 改用 QODBC 驱动
    db = QSqlDatabase::addDatabase("QODBC");

    // 2. 设置数据库名称为刚才配置的 DSN 名字
    db.setDatabaseName("uav_dsn");

    // 3. 虽然 DSN 里配了账号密码，但为了保险，这里再设一次
    db.setUserName("root");
    db.setPassword("123456"); // 使用指定的密码

    // 4. 打开连接
    if (!db.open()) {
        qDebug() << "Database connection failed:" << db.lastError().text();
        lastError = db.lastError().text();
        return false;
    }

    qDebug() << "Database connected successfully via ODBC!";
    
    // 创建users表（如果不存在）
    QSqlQuery createUsersTable;
    QString createUsersQuery = "CREATE TABLE IF NOT EXISTS users (" 
                              "id INT PRIMARY KEY AUTO_INCREMENT, " 
                              "username VARCHAR(50) UNIQUE NOT NULL, " 
                              "password VARCHAR(255) NOT NULL, " 
                              "role VARCHAR(20) NOT NULL DEFAULT 'operator')";
    
    if (!createUsersTable.exec(createUsersQuery)) {
        qDebug() << "Create users table failed:" << createUsersTable.lastError().text();
        lastError = createUsersTable.lastError().text();
        return false;
    }
    
    // 创建admins表（如果不存在）
    QSqlQuery createAdminsTable;
    QString createAdminsQuery = "CREATE TABLE IF NOT EXISTS admins (" 
                              "id INT PRIMARY KEY AUTO_INCREMENT, " 
                              "username VARCHAR(50) UNIQUE NOT NULL, " 
                              "password VARCHAR(255) NOT NULL)";
    
    if (!createAdminsTable.exec(createAdminsQuery)) {
        qDebug() << "Create admins table failed:" << createAdminsTable.lastError().text();
        lastError = createAdminsTable.lastError().text();
        return false;
    }
    
    lastError.clear();
    return true;
}

bool DatabaseManager::loginUser(QString username, QString password, bool isAdmin)
{
    lastError.clear(); // 清除之前的错误信息
    
    if (!db.isOpen()) {
        qDebug() << "Database is not open, trying to connect...";
        if (!initDatabase()) {
            qDebug() << "Failed to connect to database";
            return false;
        }
        qDebug() << "Database connected successfully";
    }
    
    QSqlQuery query;
    QString tableName = isAdmin ? "admins" : "users";
    query.prepare(QString("SELECT * FROM %1 WHERE username = :username AND password = :password").arg(tableName));
    query.bindValue(":username", username);
    query.bindValue(":password", password);
    
    if (!query.exec()) {
        qDebug() << "Query execution failed:" << query.lastError().text();
        lastError = query.lastError().text();
        return false;
    }
    
    return query.next();
}

bool DatabaseManager::registerUser(const QString &username, const QString &password, bool isAdmin)
{
    qDebug() << "Starting registration for" << (isAdmin ? "admin" : "user") << ":" << username;
    
    // 检查是否已经有注册请求在处理中
    if (isRegistering) {
        qDebug() << "Registration already in progress, please wait...";
        lastError = "Registration already in progress, please wait...";
        return false;
    }
    
    // 设置注册中标志位
    isRegistering = true;
    lastError.clear(); // 清除之前的错误信息
    
    if (!db.isOpen()) {
        qDebug() << "Database is not open, trying to connect...";
        if (!initDatabase()) {
            qDebug() << "Failed to connect to database";
            isRegistering = false; // 重置标志位
            return false;
        }
        qDebug() << "Database connected successfully";
    }
    
    QString tableName = isAdmin ? "admins" : "users";
    
    // Check if username already exists
    QSqlQuery checkQuery;
    checkQuery.prepare(QString("SELECT id FROM %1 WHERE username = :username").arg(tableName));
    checkQuery.bindValue(":username", username);
    
    if (!checkQuery.exec()) {
        qDebug() << "Check username failed:" << checkQuery.lastError().text();
        lastError = checkQuery.lastError().text();
        isRegistering = false; // 重置标志位
        return false;
    }
    
    if (checkQuery.next()) {
        qDebug() << "Username already exists:" << username;
        lastError = "Username already exists";
        isRegistering = false; // 重置标志位
        return false;
    }
    
    // Insert new user
    QSqlQuery insertQuery;
    if (isAdmin) {
        // 管理员表没有role字段
        insertQuery.prepare(QString("INSERT INTO %1 (username, password) VALUES (:username, :password)").arg(tableName));
    } else {
        // 普通用户表有role字段，默认设置为operator
        insertQuery.prepare(QString("INSERT INTO %1 (username, password, role) VALUES (:username, :password, 'operator')").arg(tableName));
    }
    
    insertQuery.bindValue(":username", username);
    insertQuery.bindValue(":password", password);
    
    if (!insertQuery.exec()) {
        qDebug() << "Insert user failed:" << insertQuery.lastError().text();
        lastError = insertQuery.lastError().text();
        isRegistering = false; // 重置标志位
        return false;
    }
    
    qDebug() << (isAdmin ? "Admin" : "User") << "registered successfully:" << username;
    lastError.clear();
    isRegistering = false; // 重置标志位
    return true;
}

QString DatabaseManager::getLastError() const
{
    return lastError;
}

QSqlDatabase& DatabaseManager::getDatabase()
{
    return db;
}
