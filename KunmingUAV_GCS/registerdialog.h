#ifndef REGISTERDIALOG_H
#define REGISTERDIALOG_H

#include <QDialog>

namespace Ui {
class RegisterDialog;
}

class RegisterDialog : public QDialog
{
    Q_OBJECT

public:
    explicit RegisterDialog(QWidget *parent = nullptr);
    ~RegisterDialog();
    QString getUsername() const;

protected:
    void closeEvent(QCloseEvent *event) override;

private slots:
    void on_registerButton_clicked();
    void on_cancelButton_clicked();

private:
    Ui::RegisterDialog *ui;
    void setupStyle();
    QString registeredUsername;
    bool isRegistering; // 防止重复注册的标志位
};

#endif // REGISTERDIALOG_H