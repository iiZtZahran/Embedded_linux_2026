#include "gpsclient.h"

#include <QJsonArray>
#include <QJsonDocument>

using namespace Qt::StringLiterals;

GpsClient::GpsClient(QObject *parent)
    : QObject(parent)
{
    // HMI_GPSD=host:port uses a gpsd on another machine.
    const QString address = qEnvironmentVariable("HMI_GPSD", u"127.0.0.1:2947"_s);
    m_host = address.section(u':', 0, 0);
    if (const quint16 port = address.section(u':', 1, 1).toUShort())
        m_port = port;

    m_reconnect.setInterval(5000);
    m_reconnect.setSingleShot(true);
    connect(&m_reconnect, &QTimer::timeout, this, &GpsClient::connectToGpsd);

    // gpsd reports once a second. Silence means that the receiver is gone.
    m_fixTimeout.setInterval(5000);
    m_fixTimeout.setSingleShot(true);
    connect(&m_fixTimeout, &QTimer::timeout, this, &GpsClient::loseFix);

    connect(&m_socket, &QTcpSocket::connected, this, [this] {
        m_socket.write("?WATCH={\"enable\":true,\"json\":true};\n");
    });
    connect(&m_socket, &QTcpSocket::readyRead, this, &GpsClient::readLines);
    connect(&m_socket, &QTcpSocket::stateChanged, this, [this](QAbstractSocket::SocketState state) {
        if (state == QAbstractSocket::UnconnectedState) {
            reset();
            m_reconnect.start();
        }
    });

    connectToGpsd();
}

void GpsClient::connectToGpsd()
{
    m_socket.connectToHost(m_host, m_port);
}

void GpsClient::readLines()
{
    while (m_socket.canReadLine()) {
        const QJsonObject report = QJsonDocument::fromJson(m_socket.readLine()).object();
        if (!report.isEmpty())
            handleReport(report);
    }
}

void GpsClient::handleReport(const QJsonObject &report)
{
    const QString type = report["class"_L1].toString();

    if (type == "DEVICES"_L1) {
        m_receiver = !report["devices"_L1].toArray().isEmpty();
        if (!m_receiver)
            m_fix = false;
    } else if (type == "DEVICE"_L1) {
        // "activated" is missing or 0 when the receiver was unplugged.
        const QJsonValue activated = report["activated"_L1];
        m_receiver = activated.isString() || activated.toDouble() > 0;
        if (!m_receiver)
            m_fix = false;
    } else if (type == "SKY"_L1) {
        const QJsonArray satellites = report["satellites"_L1].toArray();
        if (satellites.isEmpty() && !report.contains("nSat"_L1))
            return; // Only the precision values.
        int used = 0;
        for (const QJsonValue &satellite : satellites)
            used += satellite["used"_L1].toBool();
        m_satellitesSeen = report["nSat"_L1].toInt(int(satellites.size()));
        m_satellitesUsed = report["uSat"_L1].toInt(used);
    } else if (type == "TPV"_L1) {
        m_receiver = true;
        const bool valid = report["mode"_L1].toInt() >= 2 && report["lat"_L1].isDouble()
                && report["lon"_L1].isDouble();
        if (!valid) {
            loseFix();
            return;
        }
        m_fix = true;
        m_latitude = report["lat"_L1].toDouble();
        m_longitude = report["lon"_L1].toDouble();
        m_altitude = report["altMSL"_L1].toDouble(report["alt"_L1].toDouble(m_altitude));
        m_speed = report["speed"_L1].toDouble(0);
        // The course is noise below walking speed.
        if (m_speed > 1 && report["track"_L1].isDouble())
            m_heading = report["track"_L1].toDouble();
        m_fixTimeout.start();
        emit changed();
        emit positionUpdated();
        return;
    } else {
        return;
    }
    emit changed();
}

void GpsClient::loseFix()
{
    m_fixTimeout.stop();
    m_fix = false;
    m_speed = 0;
    emit changed();
}

void GpsClient::reset()
{
    m_receiver = false;
    m_satellitesUsed = 0;
    m_satellitesSeen = 0;
    loseFix();
}
