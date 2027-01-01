#include "systemcontrol.h"

#include <QDebug>

SystemControl::SystemControl(QObject *parent)
    : QObject(parent)
{
    // Let systemctl's own messages reach the journal.
    m_systemctl.setProcessChannelMode(QProcess::ForwardedChannels);

    connect(&m_systemctl, &QProcess::errorOccurred, this, [this] {
        qWarning() << "systemctl:" << m_systemctl.errorString();
    });
    connect(&m_systemctl, &QProcess::finished, this,
            [this](int exitCode, QProcess::ExitStatus status) {
                if (status == QProcess::NormalExit && exitCode != 0)
                    qWarning() << "systemctl" << m_systemctl.arguments()
                               << "failed with exit code" << exitCode;
            });
}

void SystemControl::powerOff()
{
    runSystemctl(QStringLiteral("poweroff"));
}

void SystemControl::reboot()
{
    runSystemctl(QStringLiteral("reboot"));
}

void SystemControl::openTerminal()
{
    if (!QProcess::startDetached(QStringLiteral("xterm"), {}))
        qWarning() << "Could not start xterm";
}

// systemd stops all services and unmounts the file systems first, which
// calling reboot(2) directly would skip.
void SystemControl::runSystemctl(const QString &verb)
{
    if (m_systemctl.state() != QProcess::NotRunning)
        return; // A request is already on its way.

    m_systemctl.start(QStringLiteral("systemctl"), {verb});
}
