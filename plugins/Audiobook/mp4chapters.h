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

#ifndef AUDIOBOOK_MP4CHAPTERS_H
#define AUDIOBOOK_MP4CHAPTERS_H

#include <QString>
#include <QVariantList>

/*
 * Reads chapter marks from MP4/M4B files. GStreamer's qtdemux does not
 * expose them as a TOC, but nearly every audiobook in this format has
 * them, either as a QuickTime chapter text track (tref/chap) or as a
 * Nero "chpl" atom. Returns a list of {title, startMs}; empty if none.
 */
namespace Mp4Chapters {
QVariantList read(const QString &path);
}

#endif
