#ifndef GPSCLIENT_H
#define GPSCLIENT_H

#include <QJsonObject>
#include <QObject>
#include <QTcpSocket>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

// Reads the position from gpsd, which finds USB receivers by itself.
class GpsClient : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Gps)
    QML_SINGLETON
    Q_PROPERTY(bool receiver READ receiver NOTIFY changed)
    Q_PROPERTY(bool fix READ fix NOTIFY changed)
    Q_PROPERTY(double latitude READ latitude NOTIFY changed)
    Q_PROPERTY(double longitude READ longitude NOTIFY changed)
    Q_PROPERTY(double altitude READ altitude NOTIFY changed)
    Q_PROPERTY(double speed READ speed NOTIFY changed)     // m/s
    Q_PROPERTY(double heading READ heading NOTIFY changed) // degrees, kept while standing still
    Q_PROPERTY(int satellitesUsed READ satellitesUsed NOTIFY changed)
    Q_PROPERTY(int satellitesSeen READ satellitesSeen NOTIFY changed)

public:
    explicit GpsClient(QObject *parent = nullptr);

    bool receiver() const { return m_receiver; }
    bool fix() const { return m_fix; }
    double latitude() const { return m_latitude; }
    double longitude() const { return m_longitude; }
    double altitude() const { return m_altitude; }
    double speed() const { return m_speed; }
    double heading() const { return m_heading; }
    int satellitesUsed() const { return m_satellitesUsed; }
    int satellitesSeen() const { return m_satellitesSeen; }

signals:
    void changed();
    void positionUpdated();

private:
    void connectToGpsd();
    void readLines();
    void handleReport(const QJsonObject &report);
    void loseFix();
    void reset();

    QTcpSocket m_socket;
    QTimer m_reconnect;
    QTimer m_fixTimeout;
    QString m_host;
    quint16 m_port = 2947;
    bool m_receiver = false;
    bool m_fix = false;
    double m_latitude = 0;
    double m_longitude = 0;
    double m_altitude = 0;
    double m_speed = 0;
    double m_heading = 0;
    int m_satellitesUsed = 0;
    int m_satellitesSeen = 0;
};

#endif // GPSCLIENT_H
