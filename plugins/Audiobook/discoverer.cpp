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

#include "discoverer.h"
#include "mp4chapters.h"

#include <QDebug>
#include <QFile>
#include <QFileInfo>
#include <QUrl>
#include <QVariantList>

#include <gst/gst.h>
#include <gst/pbutils/pbutils.h>

namespace {
const GstClockTime DISCOVER_TIMEOUT = 15 * GST_SECOND;

QString tagString(const GstTagList *tags, const char *tag)
{
    gchar *value = nullptr;
    if (!tags || !gst_tag_list_get_string(tags, tag, &value))
        return QString();
    const QString result = QString::fromUtf8(value).trimmed();
    g_free(value);
    return result;
}

void collectChapters(GList *entries, QVariantList &out)
{
    for (GList *it = entries; it; it = it->next) {
        GstTocEntry *entry = static_cast<GstTocEntry *>(it->data);
        const GstTocEntryType type = gst_toc_entry_get_entry_type(entry);
        if (type == GST_TOC_ENTRY_TYPE_EDITION) {
            collectChapters(gst_toc_entry_get_sub_entries(entry), out);
            continue;
        }
        if (type != GST_TOC_ENTRY_TYPE_CHAPTER)
            continue;
        gint64 start = 0;
        gst_toc_entry_get_start_stop_times(entry, &start, nullptr);
        QVariantMap chapter;
        chapter.insert(QStringLiteral("title"), tagString(gst_toc_entry_get_tags(entry), GST_TAG_TITLE));
        chapter.insert(QStringLiteral("startMs"), qMax<qint64>(0, start / GST_MSECOND));
        out.append(chapter);
    }
}

QString writeCover(const GstTagList *tags, const QString &coverBase)
{
    GstSample *sample = nullptr;
    if (!gst_tag_list_get_sample(tags, GST_TAG_IMAGE, &sample)
        && !gst_tag_list_get_sample(tags, GST_TAG_PREVIEW_IMAGE, &sample))
        return QString();

    QString path;
    GstBuffer *buffer = gst_sample_get_buffer(sample);
    GstMapInfo map;
    if (buffer && gst_buffer_map(buffer, &map, GST_MAP_READ)) {
        QString ext = QStringLiteral(".jpg");
        if (GstCaps *caps = gst_sample_get_caps(sample)) {
            const gchar *media = gst_structure_get_name(gst_caps_get_structure(caps, 0));
            if (g_strcmp0(media, "image/png") == 0)
                ext = QStringLiteral(".png");
        }
        QFile file(coverBase + ext);
        if (file.open(QIODevice::WriteOnly)) {
            file.write(reinterpret_cast<const char *>(map.data), map.size);
            path = file.fileName();
        }
        gst_buffer_unmap(buffer, &map);
    }
    gst_sample_unref(sample);
    return path;
}
}

Discoverer::Discoverer(QObject *parent)
    : QObject(parent)
{
    if (!gst_is_initialized())
        gst_init(nullptr, nullptr);
}

void Discoverer::discoverBook(const QString &bookId, const QStringList &files, const QString &coverBase)
{
    GError *err = nullptr;
    GstDiscoverer *discoverer = gst_discoverer_new(DISCOVER_TIMEOUT, &err);
    if (!discoverer) {
        qWarning() << "Cannot create discoverer:" << (err ? err->message : "");
        g_clear_error(&err);
        Q_EMIT bookDiscovered(bookId, QString());
        return;
    }

    QString coverPath;
    for (const QString &path : files) {
        const QByteArray uri = QUrl::fromLocalFile(path).toEncoded();
        GstDiscovererInfo *info = gst_discoverer_discover_uri(discoverer, uri.constData(), &err);
        QVariantMap meta;
        meta.insert(QStringLiteral("path"), path);
        if (!info) {
            qWarning() << "Discovery failed for" << path << (err ? err->message : "");
            g_clear_error(&err);
            meta.insert(QStringLiteral("durationMs"), 0);
            Q_EMIT fileDiscovered(bookId, meta);
            continue;
        }
        g_clear_error(&err);

        const GstClockTime duration = gst_discoverer_info_get_duration(info);
        meta.insert(QStringLiteral("durationMs"),
                    GST_CLOCK_TIME_IS_VALID(duration) ? qint64(duration / GST_MSECOND) : qint64(0));

        const GstTagList *tags = gst_discoverer_info_get_tags(info);
        meta.insert(QStringLiteral("title"), tagString(tags, GST_TAG_TITLE));
        QString artist = tagString(tags, GST_TAG_ARTIST);
        if (artist.isEmpty())
            artist = tagString(tags, GST_TAG_ALBUM_ARTIST);
        if (artist.isEmpty())
            artist = tagString(tags, GST_TAG_COMPOSER);
        meta.insert(QStringLiteral("artist"), artist);
        meta.insert(QStringLiteral("album"), tagString(tags, GST_TAG_ALBUM));

        QVariantList chapters;
        if (const GstToc *toc = gst_discoverer_info_get_toc(info))
            collectChapters(gst_toc_get_entries(toc), chapters);
        if (chapters.isEmpty()) {
            // qtdemux doesn't expose MP4 chapters; read them ourselves.
            const QString suffix = QFileInfo(path).suffix().toLower();
            if (suffix == QLatin1String("m4b") || suffix == QLatin1String("m4a") || suffix == QLatin1String("mp4"))
                chapters = Mp4Chapters::read(path);
        }
        meta.insert(QStringLiteral("chapters"), chapters);

        if (coverPath.isEmpty() && !coverBase.isEmpty() && tags)
            coverPath = writeCover(tags, coverBase);

        gst_discoverer_info_unref(info);
        Q_EMIT fileDiscovered(bookId, meta);
    }

    g_object_unref(discoverer);
    Q_EMIT bookDiscovered(bookId, coverPath);
}
