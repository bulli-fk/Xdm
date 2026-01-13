#ifndef DATABASEMANAGER_H
#define DATABASEMANAGER_H

#include <QObject>
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QString>

class DatabaseManager : public QObject
{
    Q_OBJECT

public:
    static DatabaseManager* getInstance();
    bool loginUser(QString username, QString password, bool isAdmin = false);
    bool registerUser(const QString &username, const QString &password, bool isAdmin = false);
    QString getLastError() const;
    QSqlDatabase& getDatabase();

private:
    DatabaseManager(QObject *parent = nullptr);
    ~DatabaseManager();
    
    static DatabaseManager* instance;
    QSqlDatabase db;
    QString lastError;
    bool isRegistering; // 防止并发注册的标志位
    
    bool initDatabase();
};

#endif // DATABASEMANAGER_H