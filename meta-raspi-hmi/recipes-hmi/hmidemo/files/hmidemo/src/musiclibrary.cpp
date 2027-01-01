#include "musiclibrary.h"

#include <QDir>
#include <QDirIterator>
#include <QStandardPaths>
#include <QThreadPool>
#include <QUrl>

using namespace Qt::StringLiterals;

// Enough for a USB stick, and keeps a huge drive from filling the memory.
static constexpr int MaxTracks = 2000;

static QVariantList findTracks(const QStringList &folders)
{
    static const QStringList filters{u"*.mp3"_s, u"*.flac"_s, u"*.ogg"_s, u"*.wav"_s};

    QVariantList tracks;
    for (const QString &folder : folders) {
        QDirIterator it(folder, filters, QDir::Files | QDir::Readable,
                        QDirIterator::Subdirectories);
        while (it.hasNext() && tracks.size() < MaxTracks) {
            const QFileInfo file = it.nextFileInfo();
            if (file.fileName().startsWith("._"_L1))
                continue; // macOS metadata, not audio
            tracks.append(QVariantMap{{u"title"_s, file.completeBaseName()},
                                      {u"folder"_s, file.dir().dirName()},
                                      {u"url"_s, QUrl::fromLocalFile(file.filePath())}});
        }
    }
    std::sort(tracks.begin(), tracks.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value(u"url"_s).toUrl() < b.toMap().value(u"url"_s).toUrl();
    });
    return tracks;
}

MusicLibrary::~MusicLibrary()
{
    QThreadPool::globalInstance()->waitForDone();
}

void MusicLibrary::scan()
{
    if (m_scanning)
        return;
    m_scanning = true;
    emit scanningChanged();

    // udev-extraconf mounts USB drives below /run/media.
    QStringList folders{u"/run/media"_s,
                        QStandardPaths::writableLocation(QStandardPaths::MusicLocation)};
    const QString extra = qEnvironmentVariable("HMI_MUSIC_DIR");
    if (!extra.isEmpty())
        folders.append(extra);

    // A slow USB stick must not stop the screen.
    QThreadPool::globalInstance()->start([this, folders] {
        const QVariantList tracks = findTracks(folders);
        QMetaObject::invokeMethod(this, [this, tracks] { finish(tracks); }, Qt::QueuedConnection);
    });
}

void MusicLibrary::finish(const QVariantList &tracks)
{
    m_scanning = false;
    emit scanningChanged();
    if (tracks != m_tracks) {
        m_tracks = tracks;
        emit tracksChanged();
    }
}
