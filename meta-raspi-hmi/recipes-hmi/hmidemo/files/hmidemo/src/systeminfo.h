#ifndef SYSTEMINFO_H
#define SYSTEMINFO_H

#include <QObject>
#include <QtQml/qqmlregistration.h>

// Facts about the board, and the screen brightness.
class SystemInfo : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString board READ board CONSTANT)
    Q_PROPERTY(QString versions READ versions CONSTANT)
    Q_PROPERTY(double cpuTemperature READ cpuTemperature NOTIFY updated) // NaN when unknown
    Q_PROPERTY(int memoryUsedMb READ memoryUsedMb NOTIFY updated)
    Q_PROPERTY(int memoryTotalMb READ memoryTotalMb NOTIFY updated)
    Q_PROPERTY(QString uptime READ uptime NOTIFY updated)
    Q_PROPERTY(QString addresses READ addresses NOTIFY updated)
    Q_PROPERTY(bool hasBrightness READ hasBrightness CONSTANT)
    Q_PROPERTY(double brightness READ brightness WRITE setBrightness NOTIFY brightnessChanged)

public:
    explicit SystemInfo(QObject *parent = nullptr);

    QString board() const;
    QString versions() const;
    double cpuTemperature() const;
    int memoryUsedMb() const;
    int memoryTotalMb() const;
    QString uptime() const;
    QString addresses() const;
    bool hasBrightness() const { return m_maxBrightness > 0; }
    double brightness() const; // 0 to 1
    void setBrightness(double brightness);

    Q_INVOKABLE void refresh() { emit updated(); }
    Q_INVOKABLE QString environment(const QString &name, const QString &fallback) const;

signals:
    void updated();
    void brightnessChanged();

private:
    QString m_backlight; // Folder in /sys/class/backlight, empty for HDMI screens
    int m_maxBrightness = 0;
};

#endif // SYSTEMINFO_H
