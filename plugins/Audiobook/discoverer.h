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

#ifndef AUDIOBOOK_DISCOVERER_H
#define AUDIOBOOK_DISCOVERER_H

#include <QObject>
#include <QStringList>
#include <QVariantMap>

/*
 * Reads duration, tags, embedded chapters (TOC) and cover art of audio
 * files with GstDiscoverer. Lives on a worker thread; results are
 * delivered as QVariantMaps through queued signals.
 *
 * File metadata map: path, durationMs, title, artist, album,
 * chapters (list of {title, startMs}).
 */
class Discoverer : public QObject {
    Q_OBJECT

public:
    explicit Discoverer(QObject *parent = nullptr);

public Q_SLOTS:
    // Discovers every file of a book. When coverBase is non-empty, the
    // first embedded image found is written to coverBase + extension.
    void discoverBook(const QString &bookId, const QStringList &files, const QString &coverBase);

Q_SIGNALS:
    void fileDiscovered(const QString &bookId, const QVariantMap &meta);
    void bookDiscovered(const QString &bookId, const QString &coverPath);
};

#endif
