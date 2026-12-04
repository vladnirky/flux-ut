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

#ifndef AUDIOBOOK_IMPORTER_H
#define AUDIOBOOK_IMPORTER_H

#include <QObject>
#include <QStringList>

/*
 * Turns files handed over by Content Hub into book folders below the
 * library directory. Lives on a worker thread.
 *
 * - Each ZIP becomes one book: its audio files and images are extracted,
 *   a single top-level folder inside the archive is dropped.
 * - Audio files picked together become one book, unless all of them are
 *   M4B files (or there is only one file): then each file is its own book.
 * - Images picked together with audio files go into that book (covers).
 *
 * The incoming files are copies owned by the app (Content Hub's persistent
 * app store), so they are moved, and ZIPs are deleted after extraction.
 */
class Importer : public QObject {
    Q_OBJECT
public:
    using QObject::QObject;

    static bool isAudioFile(const QString &path);
    static bool isImageFile(const QString &path);

public Q_SLOTS:
    void run(const QStringList &paths, const QString &libraryDir);

Q_SIGNALS:
    void progress(double fraction);
    // folders: the book folders created. errors: user-readable messages.
    void finished(const QStringList &folders, const QStringList &errors);

private:
    QString extractZip(const QString &zipPath, const QString &libraryDir, QString *error);
    void reportBytes(qint64 bytes);

    qint64 m_total = 0;
    qint64 m_done = 0;
    double m_lastReported = -1;
};

#endif
