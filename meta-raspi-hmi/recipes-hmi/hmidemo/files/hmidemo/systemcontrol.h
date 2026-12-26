#ifndef SYSTEMCONTROL_H
#define SYSTEMCONTROL_H

#include <QObject>
#include <QProcess>
#include <QtQml/qqmlregistration.h>

// System actions offered to the user interface.
class SystemControl : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit SystemControl(QObject *parent = nullptr);

    Q_INVOKABLE void powerOff();
    Q_INVOKABLE void reboot();
    Q_INVOKABLE void openTerminal();

private:
    void runSystemctl(const QString &verb);

    QProcess m_systemctl;
};

#endif // SYSTEMCONTROL_H
