#include "systeminfo.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QNetworkInterface>
#include <QSysInfo>
#include <QtNumeric>

#include <algorithm>

using namespace Qt::StringLiterals;

static QByteArray readFile(const QString &path)
{
    QFile file(path);
    return file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray();
}

// Value in kB of a line such as "MemTotal:  948308 kB".
static qint64 memoryValue(const QByteArray &name)
{
    for (const QByteArray &line : readFile(u"/proc/meminfo"_s).split('\n')) {
        if (line.startsWith(name + ':'))
            return line.mid(name.size() + 1).simplified().split(' ').constFirst().toLongLong();
    }
    return 0;
}

SystemInfo::SystemInfo(QObject *parent)
    : QObject(parent)
{
    const QString root = u"/sys/class/backlight"_s;
    const QStringList devices = QDir(root).entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    if (!devices.isEmpty()) {
        m_backlight = root + u'/' + devices.constFirst();
        m_maxBrightness = readFile(m_backlight + "/max_brightness"_L1).trimmed().toInt();
    }
}

QString SystemInfo::board() const
{
    QByteArray model = readFile(u"/proc/device-tree/model"_s);
    while (model.endsWith('\0'))
        model.chop(1);
    return model.isEmpty() ? QSysInfo::machineHostName() : QString::fromUtf8(model);
}

QString SystemInfo::versions() const
{
    return tr("App %1, Qt %2, %3, Linux %4")
        .arg(QCoreApplication::applicationVersion(), QLatin1String(qVersion()),
             QSysInfo::prettyProductName(), QSysInfo::kernelVersion());
}

double SystemInfo::cpuTemperature() const
{
    bool ok = false;
    const double value = readFile(u"/sys/class/thermal/thermal_zone0/temp"_s).trimmed().toDouble(&ok);
    return ok ? value / 1000 : qQNaN();
}

int SystemInfo::memoryUsedMb() const
{
    return int((memoryValue("MemTotal") - memoryValue("MemAvailable")) / 1024);
}

int SystemInfo::memoryTotalMb() const
{
    return int(memoryValue("MemTotal") / 1024);
}

QString SystemInfo::uptime() const
{
    const qint64 minutes = qint64(readFile(u"/proc/uptime"_s).split(' ').constFirst().toDouble()) / 60;
    return tr("%1 h %2 min").arg(minutes / 60).arg(minutes % 60);
}

QString SystemInfo::addresses() const
{
    QStringList result;
    const QList<QNetworkInterface> interfaces = QNetworkInterface::allInterfaces();
    for (const QNetworkInterface &interface : interfaces) {
        if (interface.flags().testFlag(QNetworkInterface::IsLoopBack)
            || !interface.flags().testFlag(QNetworkInterface::IsRunning))
            continue;
        const QList<QNetworkAddressEntry> entries = interface.addressEntries();
        for (const QNetworkAddressEntry &entry : entries) {
            if (entry.ip().protocol() == QAbstractSocket::IPv4Protocol)
                result.append(interface.name() + u' ' + entry.ip().toString());
        }
    }
    return result.join(", "_L1);
}

double SystemInfo::brightness() const
{
    if (!hasBrightness())
        return 1;
    return readFile(m_backlight + "/brightness"_L1).trimmed().toDouble() / m_maxBrightness;
}

void SystemInfo::setBrightness(double brightness)
{
    if (!hasBrightness())
        return;
    // Never completely dark, or the slider cannot be found again.
    const int value = std::max(1, qRound(std::clamp(brightness, 0.05, 1.0) * m_maxBrightness));
    QFile file(m_backlight + "/brightness"_L1);
    if (file.open(QIODevice::WriteOnly))
        file.write(QByteArray::number(value));
    emit brightnessChanged();
}

QString SystemInfo::environment(const QString &name, const QString &fallback) const
{
    return qEnvironmentVariable(name.toLatin1().constData(), fallback);
}
