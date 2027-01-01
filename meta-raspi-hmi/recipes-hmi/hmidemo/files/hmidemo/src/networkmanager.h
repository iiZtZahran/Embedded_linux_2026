#ifndef NETWORKMANAGER_H
#define NETWORKMANAGER_H

#include <QDBusContext>
#include <QDBusObjectPath>
#include <QObject>
#include <QTimer>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

// Wi-Fi networks and radio switches, through ConnMan's D-Bus interface.
class NetworkManager : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Network)
    QML_SINGLETON
    Q_PROPERTY(bool available READ available NOTIFY changed)
    Q_PROPERTY(bool connected READ connected NOTIFY changed)
    Q_PROPERTY(bool wifiPresent READ wifiPresent NOTIFY changed)
    Q_PROPERTY(bool wifiPowered READ wifiPowered NOTIFY changed)
    Q_PROPERTY(bool wifiConnected READ wifiConnected NOTIFY changed)
    Q_PROPERTY(bool bluetoothPresent READ bluetoothPresent NOTIFY changed)
    Q_PROPERTY(bool bluetoothPowered READ bluetoothPowered NOTIFY changed)
    Q_PROPERTY(QVariantList wifiNetworks READ wifiNetworks NOTIFY changed)
    Q_PROPERTY(QString error READ error NOTIFY changed)

public:
    explicit NetworkManager(QObject *parent = nullptr);
    ~NetworkManager() override;

    bool available() const { return m_available; }
    bool connected() const { return m_state == u"ready" || m_state == u"online"; }
    bool wifiPresent() const { return m_technologies.contains(QStringLiteral("wifi")); }
    bool wifiPowered() const { return powered(QStringLiteral("wifi")); }
    bool wifiConnected() const;
    bool bluetoothPresent() const { return m_technologies.contains(QStringLiteral("bluetooth")); }
    bool bluetoothPowered() const { return powered(QStringLiteral("bluetooth")); }
    QVariantList wifiNetworks() const { return m_networks; }
    QString error() const { return m_error; }

    Q_INVOKABLE void setWifiPowered(bool on) { setPowered(QStringLiteral("wifi"), on); }
    Q_INVOKABLE void setBluetoothPowered(bool on) { setPowered(QStringLiteral("bluetooth"), on); }
    Q_INVOKABLE void scanWifi();
    Q_INVOKABLE void connectTo(const QString &path, const QString &passphrase = {});
    Q_INVOKABLE void disconnectFrom(const QString &path);
    Q_INVOKABLE void forget(const QString &path);

signals:
    void changed();
    // ConnMan asked for a password and there was none, or it was wrong.
    void passphraseNeeded(const QString &path);

private slots:
    void scheduleRefresh() { m_refresh.start(); }

private:
    friend class ConnmanAgent;

    bool powered(const QString &type) const;
    void setPowered(const QString &type, bool on);
    void setAvailable(bool available);
    void refresh();
    void callService(const QString &path, const QString &method);
    void setError(const QString &error);
    QString takePassphrase(const QString &path);

    QTimer m_refresh;
    bool m_available = false;
    QString m_state;
    QVariantMap m_technologies; // type -> {path, powered}
    QVariantList m_networks;
    QString m_error;
    QString m_pendingPath;
    QString m_pendingPassphrase;
};

// ConnMan calls this object to get the password of a network.
class ConnmanAgent : public QObject, protected QDBusContext
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "net.connman.Agent")

public:
    explicit ConnmanAgent(NetworkManager *manager) : QObject(manager), m_manager(manager) { }

public slots:
    void Release() { }
    void Cancel() { }
    void ReportError(const QDBusObjectPath &service, const QString &error);
    QVariantMap RequestInput(const QDBusObjectPath &service, const QVariantMap &fields);

private:
    NetworkManager *m_manager;
};

#endif // NETWORKMANAGER_H
