#ifndef ADMINMAINWINDOW_H
#define ADMINMAINWINDOW_H

#include <QApplication>
#include <QMainWindow>
#include <QTableView>
#include <QPushButton>
#include <QVBoxLayout>
#include <QHBoxLayout>
#include <QLabel>
#include <QSqlTableModel>

class AdminMainWindow : public QMainWindow
{
    Q_OBJECT

public:
    explicit AdminMainWindow(QWidget *parent = nullptr);
    ~AdminMainWindow();

private slots:
    void onAddUser();
    void onEditUser();
    void onDeleteUser();
    void onRefreshTable();
    void onLogout();
    void onExit();

private:
    void setupUI();
    void setupDatabaseModel();
    
    QTableView *userTableView;
    QSqlTableModel *userTableModel;
    
    QPushButton *addButton;
    QPushButton *editButton;
    QPushButton *deleteButton;
    QPushButton *refreshButton;
    QPushButton *logoutButton;
    QPushButton *exitButton;
};

#endif // ADMINMAINWINDOW_H
