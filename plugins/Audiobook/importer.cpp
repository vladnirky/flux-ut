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

#include "importer.h"

#include <QDateTime>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QStorageInfo>

#include <unzip.h>

#include <algorithm>

namespace {
const QStringList AUDIO_SUFFIXES = {
    QStringLiteral("mp3"), QStringLiteral("m4a"), QStringLiteral("m4b"), QStringLiteral("aac"),
    QStringLiteral("ogg"), QStringLiteral("oga"), QStringLiteral("opus"), QStringLiteral("flac"),
    QStringLiteral("wav"), QStringLiteral("mka"), QStringLiteral("mp4"),
};
const QStringList IMAGE_SUFFIXES = {
    QStringLiteral("jpg"), QStringLiteral("jpeg"), QStringLiteral("png"), QStringLiteral("webp"),
};
// Keep some room so the phone doesn't run completely full.
const qint64 SPACE_RESERVE = 100LL * 1024 * 1024;
const int ZIP_BUFFER = 256 * 1024;

QString safeName(QString name)
{
    name.replace(QLatin1Char('/'), QLatin1Char('-'));
    name.replace(QLatin1Char('_'), QLatin1Char(' '));
    name = name.simplified();
    while (name.startsWith(QLatin1Char('.')))
        name.remove(0, 1);
    return name.left(120).trimmed();
}

// A new, not yet existing folder below dir, named after name.
QString uniqueFolder(const QString &dir, const QString &name)
{
    QString base = safeName(name);
    if (base.isEmpty())
        base = QStringLiteral("Audiobook ")
               + QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH-mm"));
    QString path = dir + QLatin1Char('/') + base;
    for (int i = 2; QFileInfo::exists(path); ++i)
        path = dir + QLatin1Char('/') + base + QStringLiteral(" (%1)").arg(i);
    return path;
}

// Name for a book made of several files: the common start of their names,
// e.g. "Moby Dick - 01.mp3", "Moby Dick - 02.mp3" -> "Moby Dick".
QString commonName(const QStringList &paths)
{
    QString prefix = QFileInfo(paths.value(0)).completeBaseName();
    for (const QString &path : paths) {
        const QString name = QFileInfo(path).completeBaseName();
        int n = 0;
        while (n < prefix.size() && n < name.size() && prefix.at(n) == name.at(n))
            ++n;
        prefix.truncate(n);
    }
    // Drop trailing track numbers and separators.
    while (!prefix.isEmpty()) {
        const QChar c = prefix.at(prefix.size() - 1);
        if (c.isDigit() || c.isSpace() || c == QLatin1Char('-') || c == QLatin1Char('_')
            || c == QLatin1Char('.') || c == QLatin1Char('('))
            prefix.chop(1);
        else
            break;
    }
    return prefix.size() >= 3 ? prefix : QString();
}

// Moves src to dst; copies if moving isn't allowed.
bool moveFile(const QString &src, const QString &dst)
{
    if (QFile::rename(src, dst))
        return true;
    if (!QFile::copy(src, dst))
        return false;
    QFile::remove(src);
    return true;
}

struct ZipEntry {
    QString path;      // relative path inside the book folder
    qint64 size = 0;
    unz64_file_pos pos;  // position in the archive
};

// Path of an archive entry, or empty if it must be skipped (folders,
// hidden files, macOS resource forks, paths escaping the target folder).
QString cleanEntryPath(const QString &raw)
{
    QString path = raw;
    path.replace(QLatin1Char('\\'), QLatin1Char('/'));
    if (path.endsWith(QLatin1Char('/')))
        return QString();
    QStringList parts;
    for (const QString &part : path.split(QLatin1Char('/'), Qt::SkipEmptyParts)) {
        if (part == QLatin1String("."))
            continue;
        if (part == QLatin1String("..") || part.startsWith(QLatin1Char('.'))
            || part == QLatin1String("__MACOSX"))
            return QString();
        parts.append(part);
    }
    return parts.join(QLatin1Char('/'));
}
}

bool Importer::isAudioFile(const QString &path)
{
    return AUDIO_SUFFIXES.contains(QFileInfo(path).suffix().toLower());
}

bool Importer::isImageFile(const QString &path)
{
    return IMAGE_SUFFIXES.contains(QFileInfo(path).suffix().toLower());
}

void Importer::reportBytes(qint64 bytes)
{
    m_done += bytes;
    const double fraction = m_total > 0 ? qMin(1.0, double(m_done) / m_total) : 0.0;
    if (fraction - m_lastReported >= 0.01 || fraction >= 1.0) {
        m_lastReported = fraction;
        Q_EMIT progress(fraction);
    }
}

void Importer::run(const QStringList &paths, const QString &libraryDir)
{
    QDir().mkpath(libraryDir);
    QStringList zips, audio, images, errors, folders;
    for (const QString &path : paths) {
        const QFileInfo info(path);
        if (!info.isFile())
            continue;
        if (info.suffix().toLower() == QLatin1String("zip"))
            zips.append(path);
        else if (isAudioFile(path))
            audio.append(path);
        else if (isImageFile(path))
            images.append(path);
        else {
            errors.append(tr("“%1” is not an audio file or ZIP.").arg(info.fileName()));
            QFile::remove(path);
        }
    }

    m_total = 0;
    m_done = 0;
    m_lastReported = -1;
    for (const QString &path : zips + audio + images)
        m_total += QFileInfo(path).size();
    Q_EMIT progress(0);

    // Loose audio files.
    const bool allM4b = std::all_of(audio.cbegin(), audio.cend(), [](const QString &f) {
        return QFileInfo(f).suffix().toLower() == QLatin1String("m4b");
    });
    QVector<QStringList> groups;
    if (audio.size() > 1 && !allM4b)
        groups.append(audio);
    else
        for (const QString &file : audio)
            groups.append(QStringList(file));

    for (const QStringList &group : qAsConst(groups)) {
        const QString name = group.size() == 1 ? QFileInfo(group.first()).completeBaseName()
                                               : commonName(group);
        const QString folder = uniqueFolder(libraryDir, name);
        QDir().mkpath(folder);
        int moved = 0;
        for (const QString &file : group) {
            const qint64 size = QFileInfo(file).size();
            if (moveFile(file, folder + QLatin1Char('/') + QFileInfo(file).fileName()))
                ++moved;
            else
                errors.append(tr("Could not add “%1”.").arg(QFileInfo(file).fileName()));
            reportBytes(size);
        }
        if (moved > 0)
            folders.append(folder);
        else
            QDir(folder).removeRecursively();
    }

    // Images go with the book picked together with them, if there is one.
    for (const QString &image : qAsConst(images)) {
        const qint64 size = QFileInfo(image).size();
        if (folders.size() == 1)
            moveFile(image, folders.first() + QLatin1Char('/') + QFileInfo(image).fileName());
        else
            QFile::remove(image);
        reportBytes(size);
    }

    for (const QString &zip : qAsConst(zips)) {
        QString error;
        const QString folder = extractZip(zip, libraryDir, &error);
        if (!folder.isEmpty())
            folders.append(folder);
        if (!error.isEmpty())
            errors.append(error);
        QFile::remove(zip);
    }

    Q_EMIT progress(1.0);
    Q_EMIT finished(folders, errors);
}

QString Importer::extractZip(const QString &zipPath, const QString &libraryDir, QString *error)
{
    const QString zipName = QFileInfo(zipPath).fileName();
    const qint64 zipSize = QFileInfo(zipPath).size();
    unzFile zip = unzOpen64(QFile::encodeName(zipPath).constData());
    if (!zip) {
        *error = tr("“%1” is not a valid ZIP file.").arg(zipName);
        reportBytes(zipSize);
        return QString();
    }

    // Collect the entries worth extracting.
    QVector<ZipEntry> entries;
    qint64 totalSize = 0;
    bool encrypted = false;
    for (int rc = unzGoToFirstFile(zip); rc == UNZ_OK; rc = unzGoToNextFile(zip)) {
        unz_file_info64 info;
        if (unzGetCurrentFileInfo64(zip, &info, nullptr, 0, nullptr, 0, nullptr, 0) != UNZ_OK)
            continue;
        QByteArray rawName(int(info.size_filename), '\0');
        unzGetCurrentFileInfo64(zip, &info, rawName.data(), uLong(rawName.size()), nullptr, 0, nullptr, 0);
        // Bit 11: name is UTF-8. Older zippers use the local code page,
        // which on the systems that make them is usually UTF-8 as well.
        const QString name = (info.flag & (1 << 11)) ? QString::fromUtf8(rawName)
                                                     : QString::fromLocal8Bit(rawName);
        ZipEntry entry;
        entry.path = cleanEntryPath(name);
        if (entry.path.isEmpty() || !(isAudioFile(entry.path) || isImageFile(entry.path)))
            continue;
        entry.size = qint64(info.uncompressed_size);
        encrypted |= bool(info.flag & 1);
        unzGetFilePos64(zip, &entry.pos);
        entries.append(entry);
        totalSize += entry.size;
    }

    const bool hasAudio = std::any_of(entries.cbegin(), entries.cend(),
                                      [](const ZipEntry &e) { return isAudioFile(e.path); });
    if (!hasAudio) {
        unzClose(zip);
        *error = tr("“%1” contains no audio files.").arg(zipName);
        reportBytes(zipSize);
        return QString();
    }
    if (encrypted) {
        unzClose(zip);
        *error = tr("“%1” is password protected.").arg(zipName);
        reportBytes(zipSize);
        return QString();
    }
    const QStorageInfo storage(libraryDir);
    if (storage.isValid() && storage.bytesAvailable() - SPACE_RESERVE < totalSize) {
        unzClose(zip);
        *error = tr("Not enough free space to unpack “%1” (%2 MB needed).")
                     .arg(zipName).arg(totalSize / (1024 * 1024));
        reportBytes(zipSize);
        return QString();
    }

    // Drop a single top-level folder ("Book/01.mp3" -> "01.mp3"), but keep
    // its name for the book folder.
    QString bookName = QFileInfo(zipPath).completeBaseName();
    const QString firstTop = entries.first().path.section(QLatin1Char('/'), 0, 0);
    const bool sharedTop = std::all_of(entries.cbegin(), entries.cend(), [&firstTop](const ZipEntry &e) {
        return e.path.contains(QLatin1Char('/')) && e.path.section(QLatin1Char('/'), 0, 0) == firstTop;
    });
    if (sharedTop) {
        bookName = firstTop;
        for (ZipEntry &entry : entries)
            entry.path = entry.path.section(QLatin1Char('/'), 1);
    }

    // Progress is counted in compressed bytes, scaled from uncompressed.
    const double scale = totalSize > 0 ? double(zipSize) / totalSize : 0;
    const QString folder = uniqueFolder(libraryDir, bookName);
    QByteArray buffer(ZIP_BUFFER, Qt::Uninitialized);
    qint64 counted = 0;
    qint64 written = 0;
    bool ok = true;

    for (ZipEntry &entry : entries) {
        const QString target = folder + QLatin1Char('/') + entry.path;
        QDir().mkpath(QFileInfo(target).path());
        QFile out(target);
        if (unzGoToFilePos64(zip, &entry.pos) != UNZ_OK || unzOpenCurrentFile(zip) != UNZ_OK
            || !out.open(QIODevice::WriteOnly)) {
            ok = false;
            break;
        }
        int n;
        while ((n = unzReadCurrentFile(zip, buffer.data(), unsigned(buffer.size()))) > 0) {
            if (out.write(buffer.constData(), n) != n) {
                n = -1;
                break;
            }
            written += n;
            const qint64 scaled = qint64(written * scale);
            reportBytes(scaled - counted);
            counted = scaled;
        }
        const int closeRc = unzCloseCurrentFile(zip);
        out.close();
        if (n < 0 || closeRc != UNZ_OK) {
            ok = false;
            break;
        }
    }
    unzClose(zip);
    reportBytes(zipSize - counted);

    if (!ok) {
        QDir(folder).removeRecursively();
        *error = tr("Could not unpack “%1”. The file may be damaged, or the phone is full.").arg(zipName);
        return QString();
    }
    return folder;
}
