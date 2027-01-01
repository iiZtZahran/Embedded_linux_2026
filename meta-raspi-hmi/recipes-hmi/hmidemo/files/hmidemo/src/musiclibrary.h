#ifndef MUSICLIBRARY_H
#define MUSICLIBRARY_H

#include <QObject>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

// Finds the audio files on USB drives and in the music folder.
class MusicLibrary : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QVariantList tracks READ tracks NOTIFY tracksChanged)
    Q_PROPERTY(bool scanning READ scanning NOTIFY scanningChanged)

public:
    explicit MusicLibrary(QObject *parent = nullptr) : QObject(parent) { }
    ~MusicLibrary() override;

    QVariantList tracks() const { return m_tracks; }
    bool scanning() const { return m_scanning; }

    Q_INVOKABLE void scan();

signals:
    void tracksChanged();
    void scanningChanged();

private:
    void finish(const QVariantList &tracks);

    QVariantList m_tracks; // {title, folder, url}
    bool m_scanning = false;
};

#endif // MUSICLIBRARY_H
