#include "networkmanager.h"

#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusServiceWatcher>
#include <QDBusVariant>

using namespace Qt::StringLiterals;

// One entry of ConnMan's a(oa{sv}) lists.
struct ConnmanObject
{
    QDBusObjectPath path;
    QVariantMap properties;
};
Q_DECLARE_METATYPE(ConnmanObject)

static QDBusArgument &operator<<(QDBusArgument &argument, const ConnmanObject &object)
{
    argument.beginStructure();
    argument << object.path << object.properties;
    argument.endStructure();
    return argument;
}

static const QDBusArgument &operator>>(const QDBusArgument &argument, ConnmanObject &object)
{
    argument.beginStructure();
    argument >> object.path >> object.properties;
    argument.endStructure();
    return argument;
}

namespace {

const QString Connman = u"net.connman"_s;
const QString ManagerInterface = u"net.connman.Manager"_s;
const QString ServiceInterface = u"net.connman.Service"_s;
const QString TechnologyInterface = u"net.connman.Technology"_s;
const QString AgentPath = u"/org/raspi_hmi/agent"_s;

// Connecting includes the time for the access point and DHCP.
constexpr int ConnectTimeoutMs = 120000;

QDBusMessage managerCall(const QString &method)
{
    return QDBusMessage::createMethodCall(Connman, u"/"_s, ManagerInterface, method);
}

template<typename Reply, typename Receiver, typename Handler>
void callAsync(const QDBusMessage &message, Receiver *receiver, Handler handler, int timeout = -1)
{
    auto *watcher = new QDBusPendingCallWatcher(
        QDBusConnection::systemBus().asyncCall(message, timeout), receiver);
    QObject::connect(watcher, &QDBusPendingCallWatcher::finished, receiver,
                     [handler](QDBusPendingCallWatcher *finished) {
                         finished->deleteLater();
                         handler(Reply(*finished));
                     });
}

} // namespace

NetworkManager::NetworkManager(QObject *parent)
    : QObject(parent)
{
    qDBusRegisterMetaType<ConnmanObject>();
    qDBusRegisterMetaType<QList<ConnmanObject>>();

    // ConnMan sends many small signals, for example for every change in signal
    // strength. Collect them into one refresh.
    m_refresh.setInterval(250);
    m_refresh.setSingleShot(true);
    connect(&m_refresh, &QTimer::timeout, this, &NetworkManager::refresh);

    QDBusConnection bus = QDBusConnection::systemBus();
    if (!bus.isConnected())
        return;

    const std::pair<QString, QString> signalNames[] = {
        {ManagerInterface, u"PropertyChanged"_s},
        {ManagerInterface, u"TechnologyAdded"_s},
        {ManagerInterface, u"TechnologyRemoved"_s},
        {ManagerInterface, u"ServicesChanged"_s},
        {TechnologyInterface, u"PropertyChanged"_s},
        {ServiceInterface, u"PropertyChanged"_s},
    };
    for (const auto &[interface, name] : signalNames)
        bus.connect(Connman, QString(), interface, name, this, SLOT(scheduleRefresh()));

    bus.registerObject(AgentPath, new ConnmanAgent(this), QDBusConnection::ExportAllSlots);

    auto *watcher = new QDBusServiceWatcher(Connman, bus,
                                            QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(watcher, &QDBusServiceWatcher::serviceRegistered, this, [this] { setAvailable(true); });
    connect(watcher, &QDBusServiceWatcher::serviceUnregistered, this,
            [this] { setAvailable(false); });
    setAvailable(bus.interface()->isServiceRegistered(Connman));
}

NetworkManager::~NetworkManager() = default;

void NetworkManager::setAvailable(bool available)
{
    m_available = available;
    if (available) {
        QDBusMessage message = managerCall(u"RegisterAgent"_s);
        message << QVariant::fromValue(QDBusObjectPath(AgentPath));
        QDBusConnection::systemBus().asyncCall(message);
        refresh();
    } else {
        m_state.clear();
        m_technologies.clear();
        m_networks.clear();
    }
    emit changed();
}

void NetworkManager::refresh()
{
    if (!m_available)
        return;

    callAsync<QDBusPendingReply<QVariantMap>>(
        managerCall(u"GetProperties"_s), this, [this](const QDBusPendingReply<QVariantMap> &reply) {
            if (reply.isError())
                return;
            m_state = reply.value().value(u"State"_s).toString();
            emit changed();
        });

    using Objects = QDBusPendingReply<QList<ConnmanObject>>;
    callAsync<Objects>(managerCall(u"GetTechnologies"_s), this, [this](const Objects &reply) {
        if (reply.isError())
            return;
        m_technologies.clear();
        for (const ConnmanObject &technology : reply.value()) {
            m_technologies.insert(technology.properties.value(u"Type"_s).toString(),
                                  QVariantMap{{u"path"_s, technology.path.path()},
                                              {u"powered"_s,
                                               technology.properties.value(u"Powered"_s)}});
        }
        emit changed();
    });

    callAsync<Objects>(managerCall(u"GetServices"_s), this, [this](const Objects &reply) {
        if (reply.isError())
            return;
        m_networks.clear();
        for (const ConnmanObject &service : reply.value()) {
            const QVariantMap &properties = service.properties;
            const QString name = properties.value(u"Name"_s).toString();
            if (properties.value(u"Type"_s).toString() != "wifi"_L1 || name.isEmpty())
                continue; // Hidden networks have no name.
            const QStringList security = properties.value(u"Security"_s).toStringList();
            const QString state = properties.value(u"State"_s).toString();
            m_networks.append(QVariantMap{
                {u"path"_s, service.path.path()},
                {u"name"_s, name},
                {u"strength"_s, properties.value(u"Strength"_s).toInt()},
                {u"secured"_s, !security.isEmpty() && !security.contains(u"none"_s)},
                {u"saved"_s, properties.value(u"Favorite"_s).toBool()},
                {u"connected"_s, state == "ready"_L1 || state == "online"_L1},
                {u"busy"_s, state == "association"_L1 || state == "configuration"_L1},
            });
        }
        emit changed();
    });
}

bool NetworkManager::wifiConnected() const
{
    for (const QVariant &network : m_networks) {
        if (network.toMap().value(u"connected"_s).toBool())
            return true;
    }
    return false;
}

bool NetworkManager::powered(const QString &type) const
{
    return m_technologies.value(type).toMap().value(u"powered"_s).toBool();
}

void NetworkManager::setPowered(const QString &type, bool on)
{
    const QString path = m_technologies.value(type).toMap().value(u"path"_s).toString();
    if (path.isEmpty())
        return;
    QDBusMessage message = QDBusMessage::createMethodCall(Connman, path, TechnologyInterface,
                                                          u"SetProperty"_s);
    message << u"Powered"_s << QVariant::fromValue(QDBusVariant(on));
    callAsync<QDBusPendingReply<>>(message, this, [this, type, on](const QDBusPendingReply<> &reply) {
        setError(reply.isError() ? reply.error().message() : QString());
        if (!reply.isError() && on && type == "wifi"_L1)
            scanWifi();
        scheduleRefresh();
    });
}

void NetworkManager::scanWifi()
{
    const QString path = m_technologies.value(u"wifi"_s).toMap().value(u"path"_s).toString();
    if (path.isEmpty())
        return;
    callAsync<QDBusPendingReply<>>(
        QDBusMessage::createMethodCall(Connman, path, TechnologyInterface, u"Scan"_s), this,
        [this](const QDBusPendingReply<> &) { scheduleRefresh(); });
}

void NetworkManager::connectTo(const QString &path, const QString &passphrase)
{
    m_pendingPath = path;
    m_pendingPassphrase = passphrase;
    setError({});
    callService(path, u"Connect"_s);
}

void NetworkManager::disconnectFrom(const QString &path)
{
    callService(path, u"Disconnect"_s);
}

void NetworkManager::forget(const QString &path)
{
    callService(path, u"Remove"_s);
}

void NetworkManager::callService(const QString &path, const QString &method)
{
    callAsync<QDBusPendingReply<>>(
        QDBusMessage::createMethodCall(Connman, path, ServiceInterface, method), this,
        [this](const QDBusPendingReply<> &reply) {
            if (reply.isError()) {
                // The person is being asked for the password, which is no error.
                const QString name = reply.error().name();
                if (!name.endsWith("OperationCanceled"_L1) && !name.endsWith("AlreadyConnected"_L1)
                    && !name.endsWith("InProgress"_L1)) {
                    setError(tr("Could not connect: %1").arg(reply.error().message()));
                }
            }
            scheduleRefresh();
        },
        ConnectTimeoutMs);
}

void NetworkManager::setError(const QString &error)
{
    if (m_error == error)
        return;
    m_error = error;
    emit changed();
}

// A password is used once, so that a wrong one is asked for again.
QString NetworkManager::takePassphrase(const QString &path)
{
    if (path != m_pendingPath)
        return {};
    return std::exchange(m_pendingPassphrase, QString());
}

void ConnmanAgent::ReportError(const QDBusObjectPath &service, const QString &error)
{
    Q_UNUSED(service)
    m_manager->setError(error == "invalid-key"_L1 ? tr("Wrong password") : error);
}

QVariantMap ConnmanAgent::RequestInput(const QDBusObjectPath &service, const QVariantMap &fields)
{
    const QString passphrase = m_manager->takePassphrase(service.path());
    if (!fields.contains(u"Passphrase"_s) || passphrase.isEmpty()) {
        sendErrorReply(u"net.connman.Agent.Error.Canceled"_s, u"No password"_s);
        emit m_manager->passphraseNeeded(service.path());
        return {};
    }
    return {{u"Passphrase"_s, passphrase}};
}
