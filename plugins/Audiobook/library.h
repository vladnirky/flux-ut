/*
 * Copyright (C) 2026  wthskll
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; version 3.
 *
 * flux is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */

#ifndef AUDIOBOOK_LIBRARY_H
#define AUDIOBOOK_LIBRARY_H

#include <QAbstractListModel>
#include <QJsonObject>
#include <QSettings>
#include <QStringList>
#include <QThread>
#include <QVariantList>
#include <QVector>

class Discoverer;
class Importer;

struct Book {
    QString id;               // folder path, or file path for single-file books
    QString folder;           // where to look for cover images
    bool ownsFolder = false;  // false for single files lying loose in the library folder
    QStringList files;        // absolute paths in playback order
    QVector<qint64> durations;
    QString title;
    QString author;
    QString coverPath;
    QVariantList chapters;    // book-wide {title, startMs, durationMs}
    bool ready = false;       // metadata discovered

    int fileIndex = 0;
    qint64 filePositionMs = 0;
    double rate = 0;          // 0 = use default rate
    qint64 lastPlayed = 0;
    bool finished = false;

    qint64 durationMs() const;
    qint64 fileOffset(int index) const;
    qint64 positionMs() const { return fileOffset(fileIndex) + filePositionMs; }
};

/*
 * All books in the app's own library folder
 * (~/.local/share/flux.wthskll/books). The app can't read the user's files
 * (no *_files policy group, so no manual OpenStore review): books are
 * imported through Content Hub, see Importer, and belong to the app.
 *
 * Folder rules: every sub folder containing audio is one book (nested
 * folders such as CD1/CD2 belong to it). Loose files are books of their own.
 */
class Library : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(bool importing READ importing NOTIFY importingChanged)
    Q_PROPERTY(double importProgress READ importProgress NOTIFY importProgressChanged)
    Q_PROPERTY(qint64 usedBytes READ usedBytes NOTIFY countChanged)
    Q_PROPERTY(bool onboardingDone READ onboardingDone WRITE setOnboardingDone NOTIFY onboardingDoneChanged)
    Q_PROPERTY(bool backgroundGuideSeen READ backgroundGuideSeen WRITE setBackgroundGuideSeen NOTIFY backgroundGuideSeenChanged)
    Q_PROPERTY(double defaultRate READ defaultRate WRITE setDefaultRate NOTIFY defaultRateChanged)
    Q_PROPERTY(bool scanning READ scanning NOTIFY scanningChanged)
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)
    Q_PROPERTY(QString continueBookId READ continueBookId NOTIFY continueBookIdChanged)

public:
    enum Roles {
        BookIdRole = Qt::UserRole + 1,
        TitleRole,
        AuthorRole,
        CoverRole,
        DurationRole,
        PositionRole,
        ProgressRole,
        RateRole,
        LastPlayedRole,
        FinishedRole,
        ReadyRole,
        FileCountRole,
        ChapterCountRole,
        SizeRole,
    };

    explicit Library(QObject *parent = nullptr);
    ~Library();

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    QString libraryDir() const;
    bool importing() const { return m_importing; }
    double importProgress() const { return m_importProgress; }
    qint64 usedBytes() const;
    bool onboardingDone() const;
    void setOnboardingDone(bool done);
    bool backgroundGuideSeen() const;
    void setBackgroundGuideSeen(bool seen);
    double defaultRate() const;
    void setDefaultRate(double rate);
    bool scanning() const { return m_pendingDiscoveries > 0; }
    QString continueBookId() const;

    Q_INVOKABLE void rescan();
    // Files from a Content Hub transfer (file:// URLs or paths), see Importer.
    Q_INVOKABLE void importFiles(const QStringList &urls);
    // Deletes the book's files from the phone and forgets its progress.
    Q_INVOKABLE void removeBook(const QString &bookId);
    Q_INVOKABLE QVariantMap get(const QString &bookId) const;
    Q_INVOKABLE QString bookIdAt(int row) const;
    Q_INVOKABLE void resetProgress(const QString &bookId);

    const Book *find(const QString &bookId) const;
    void saveProgress(const QString &bookId, int fileIndex, qint64 filePositionMs,
                      double rate, bool finished);
    void touch(const QString &bookId);  // mark as just listened, keep position
    void updateFileDuration(const QString &bookId, int fileIndex, qint64 durationMs);

Q_SIGNALS:
    void importingChanged();
    void importProgressChanged();
    // titles: names of the books added. errors: user-readable messages.
    void importFinished(const QStringList &titles, const QStringList &errors);
    void requestImport(const QStringList &paths, const QString &libraryDir);
    void onboardingDoneChanged();
    void backgroundGuideSeenChanged();
    void defaultRateChanged();
    void scanningChanged();
    void countChanged();
    void continueBookIdChanged();
    void bookUpdated(const QString &bookId);
    void requestDiscovery(const QString &bookId, const QStringList &files, const QString &coverBase);

private:
    void onFileDiscovered(const QString &bookId, const QVariantMap &meta);
    void onBookDiscovered(const QString &bookId, const QString &coverPath);
    void onImportFinished(const QStringList &folders, const QStringList &errors);
    void cleanIncoming() const;
    void scanFolder(const QString &root, QVector<Book> &out) const;
    void applyMetadata(Book &book) const;
    void loadProgress(Book &book) const;
    void notifyChanged(int row);
    int rowOf(const QString &bookId) const;
    void loadCache();
    void saveCache();
    QString coverCacheBase(const QString &bookId) const;
    static QString settingsKey(const QString &bookId);

    QVector<Book> m_books;
    QSettings m_settings;
    QJsonObject m_fileCache;   // path -> {mtime, size, meta...}
    QJsonObject m_coverCache;  // bookId -> cover path
    QThread m_workerThread;
    Discoverer *m_discoverer = nullptr;
    int m_pendingDiscoveries = 0;
    QThread m_importThread;
    Importer *m_importer = nullptr;
    bool m_importing = false;
    double m_importProgress = 0;
};

#endif
