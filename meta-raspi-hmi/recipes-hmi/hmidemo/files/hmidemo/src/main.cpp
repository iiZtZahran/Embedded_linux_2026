#include "iconprovider.h"

#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    // These decide where settings and the map cache are stored.
    app.setOrganizationName(QStringLiteral("raspi-hmi"));
    app.setApplicationName(QStringLiteral("hmidemo"));
    app.setApplicationVersion(QStringLiteral(HMI_VERSION));

    for (const char *weight : {"Regular", "SemiBold"}) {
        const bool semiBold = qstrcmp(weight, "SemiBold") == 0;
        QFontDatabase::addApplicationFont(
            QStringLiteral(":/qt/qml/HmiDemo/fonts/Inter_%1%2.ttf")
                .arg(semiBold ? QStringLiteral("600") : QStringLiteral("400"),
                     QLatin1String(weight)));
    }
    app.setFont(QFont(QStringLiteral("Inter")));

    QQmlApplicationEngine engine;
    engine.addImageProvider(QStringLiteral("icon"), new IconProvider); // owned by the engine
    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreationFailed, &app,
        [] { QCoreApplication::exit(EXIT_FAILURE); }, Qt::QueuedConnection);
    engine.loadFromModule("HmiDemo", "Main");

    return app.exec();
}
