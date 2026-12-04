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

#include "mp4chapters.h"

#include <QFile>
#include <QTextCodec>
#include <QVariantMap>
#include <QVector>

namespace {
const qint64 MAX_MOOV_SIZE = 64 * 1024 * 1024;
const quint32 MAX_CHAPTERS = 10000;

constexpr quint32 fourcc(const char (&s)[5])
{
    return quint32(uchar(s[0])) << 24 | quint32(uchar(s[1])) << 16 | quint32(uchar(s[2])) << 8 | quint32(uchar(s[3]));
}

// Bounds-checked big-endian reads from the in-memory moov box.
class Data {
public:
    explicit Data(const QByteArray &bytes) : m_d(bytes) {}
    qint64 size() const { return m_d.size(); }
    bool has(qint64 pos, qint64 n) const { return pos >= 0 && n >= 0 && pos + n <= m_d.size(); }
    quint8 u8(qint64 pos) const { return has(pos, 1) ? quint8(m_d.at(int(pos))) : 0; }
    quint32 u32(qint64 pos) const
    {
        return has(pos, 4) ? quint32(u8(pos)) << 24 | quint32(u8(pos + 1)) << 16 | quint32(u8(pos + 2)) << 8 | u8(pos + 3) : 0;
    }
    quint64 u64(qint64 pos) const { return has(pos, 8) ? quint64(u32(pos)) << 32 | u32(pos + 4) : 0; }
    QByteArray bytes(qint64 pos, qint64 n) const { return has(pos, n) ? m_d.mid(int(pos), int(n)) : QByteArray(); }

private:
    const QByteArray &m_d;
};

struct Box {
    quint32 type = 0;
    qint64 begin = 0; // first byte of the payload
    qint64 end = 0;   // one past the last byte
    bool valid() const { return type != 0; }
};

QVector<Box> children(const Data &d, qint64 begin, qint64 end)
{
    QVector<Box> result;
    qint64 pos = begin;
    while (d.has(pos, 8) && pos + 8 <= end) {
        qint64 size = d.u32(pos);
        const quint32 type = d.u32(pos + 4);
        qint64 header = 8;
        if (size == 1) {
            size = qint64(d.u64(pos + 8));
            header = 16;
        } else if (size == 0) {
            size = end - pos;
        }
        if (size < header || pos + size > end)
            break;
        result.append(Box{type, pos + header, pos + size});
        pos += size;
    }
    return result;
}

Box child(const Data &d, const Box &parent, quint32 type)
{
    for (const Box &b : children(d, parent.begin, parent.end)) {
        if (b.type == type)
            return b;
    }
    return Box();
}

Box path(const Data &d, Box box, std::initializer_list<quint32> types)
{
    for (quint32 type : types) {
        box = child(d, box, type);
        if (!box.valid())
            break;
    }
    return box;
}

QByteArray readMoov(QFile &file)
{
    qint64 pos = 0;
    const qint64 fileSize = file.size();
    while (pos + 8 <= fileSize) {
        file.seek(pos);
        const QByteArray header = file.read(16);
        if (header.size() < 8)
            break;
        const Data h(header);
        qint64 size = h.u32(0);
        const quint32 type = h.u32(4);
        qint64 headerSize = 8;
        if (size == 1) {
            size = qint64(h.u64(8));
            headerSize = 16;
        } else if (size == 0) {
            size = fileSize - pos;
        }
        if (size < headerSize)
            break;
        if (type == fourcc("moov")) {
            if (size > MAX_MOOV_SIZE)
                break;
            file.seek(pos);
            return file.read(size);
        }
        pos += size;
    }
    return QByteArray();
}

QString decodeTitle(const QByteArray &raw)
{
    if (raw.size() >= 2 && uchar(raw.at(0)) == 0xFE && uchar(raw.at(1)) == 0xFF)
        return QTextCodec::codecForName("UTF-16BE")->toUnicode(raw.mid(2)).trimmed();
    return QString::fromUtf8(raw).trimmed();
}

QVariantMap chapter(const QString &title, qint64 startMs)
{
    return QVariantMap{{QStringLiteral("title"), title}, {QStringLiteral("startMs"), startMs}};
}

// QuickTime chapter track: a text track referenced via tref/chap.
QVariantList readChapterTrack(const Data &d, const Box &moov, QFile &file)
{
    QVector<Box> traks;
    for (const Box &b : children(d, moov.begin, moov.end)) {
        if (b.type == fourcc("trak"))
            traks.append(b);
    }

    quint32 chapterTrackId = 0;
    for (const Box &trak : traks) {
        const Box chap = path(d, trak, {fourcc("tref"), fourcc("chap")});
        if (chap.valid() && chap.end - chap.begin >= 4) {
            chapterTrackId = d.u32(chap.begin);
            break;
        }
    }
    if (!chapterTrackId)
        return {};

    for (const Box &trak : traks) {
        const Box tkhd = child(d, trak, fourcc("tkhd"));
        const quint32 id = d.u32(tkhd.begin + (d.u8(tkhd.begin) == 1 ? 20 : 12));
        if (!tkhd.valid() || id != chapterTrackId)
            continue;

        const Box mdhd = path(d, trak, {fourcc("mdia"), fourcc("mdhd")});
        const quint32 timescale = d.u32(mdhd.begin + (d.u8(mdhd.begin) == 1 ? 20 : 12));
        const Box stbl = path(d, trak, {fourcc("mdia"), fourcc("minf"), fourcc("stbl")});
        const Box stts = child(d, stbl, fourcc("stts"));
        const Box stsz = child(d, stbl, fourcc("stsz"));
        const Box stsc = child(d, stbl, fourcc("stsc"));
        Box stco = child(d, stbl, fourcc("stco"));
        const bool co64 = !stco.valid();
        if (co64)
            stco = child(d, stbl, fourcc("co64"));
        if (!timescale || !stts.valid() || !stsz.valid() || !stsc.valid() || !stco.valid())
            return {};

        // Sample start times
        QVector<qint64> starts;
        qint64 t = 0;
        const quint32 sttsCount = d.u32(stts.begin + 4);
        for (quint32 i = 0; i < sttsCount && starts.size() < int(MAX_CHAPTERS); ++i) {
            const quint32 count = d.u32(stts.begin + 8 + i * 8);
            const quint32 delta = d.u32(stts.begin + 12 + i * 8);
            for (quint32 s = 0; s < count && starts.size() < int(MAX_CHAPTERS); ++s) {
                starts.append(t);
                t += delta;
            }
        }

        // Sample sizes
        const quint32 fixedSize = d.u32(stsz.begin + 4);
        const quint32 sampleCount = qMin(d.u32(stsz.begin + 8), quint32(starts.size()));
        auto sampleSize = [&](quint32 i) { return fixedSize ? fixedSize : d.u32(stsz.begin + 12 + i * 4); };

        // Sample file offsets from chunk offsets + sample-to-chunk table
        const quint32 chunkCount = d.u32(stco.begin + 4);
        auto chunkOffset = [&](quint32 i) -> qint64 {
            return co64 ? qint64(d.u64(stco.begin + 8 + i * 8)) : qint64(d.u32(stco.begin + 8 + i * 4));
        };
        const quint32 stscCount = d.u32(stsc.begin + 4);
        QVector<qint64> offsets;
        quint32 sample = 0;
        for (quint32 e = 0; e < stscCount && sample < sampleCount; ++e) {
            const quint32 firstChunk = d.u32(stsc.begin + 8 + e * 12);
            const quint32 perChunk = d.u32(stsc.begin + 12 + e * 12);
            const quint32 nextFirst = e + 1 < stscCount ? d.u32(stsc.begin + 8 + (e + 1) * 12) : chunkCount + 1;
            for (quint32 c = firstChunk; c < nextFirst && c <= chunkCount && sample < sampleCount; ++c) {
                qint64 offset = chunkOffset(c - 1);
                for (quint32 s = 0; s < perChunk && sample < sampleCount; ++s, ++sample) {
                    offsets.append(offset);
                    offset += sampleSize(sample);
                }
            }
        }

        QVariantList result;
        for (int i = 0; i < offsets.size(); ++i) {
            file.seek(offsets.at(i));
            const QByteArray lenBytes = file.read(2);
            if (lenBytes.size() < 2)
                break;
            const int len = (uchar(lenBytes.at(0)) << 8) | uchar(lenBytes.at(1));
            const QString title = decodeTitle(file.read(len));
            result.append(chapter(title, starts.at(i) * 1000 / timescale));
        }
        return result;
    }
    return {};
}

// Nero chapters: moov/udta/chpl, start times in 100 ns units.
QVariantList readChpl(const Data &d, const Box &moov)
{
    const Box chpl = path(d, moov, {fourcc("udta"), fourcc("chpl")});
    if (!chpl.valid())
        return {};
    qint64 pos = chpl.begin;
    const quint8 version = d.u8(pos);
    pos += 4;
    if (version >= 1)
        pos += 4;
    const quint8 count = d.u8(pos++);
    QVariantList result;
    for (int i = 0; i < count && d.has(pos, 9); ++i) {
        const quint64 start = d.u64(pos);
        const quint8 len = d.u8(pos + 8);
        const QString title = decodeTitle(d.bytes(pos + 9, len));
        pos += 9 + len;
        result.append(chapter(title, qint64(start / 10000)));
    }
    return result;
}
}

QVariantList Mp4Chapters::read(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return {};
    const QByteArray moovBytes = readMoov(file);
    if (moovBytes.isEmpty())
        return {};
    const Data d(moovBytes);
    const Box moov{fourcc("moov"), d.u32(0) == 1 ? 16 : 8, d.size()};

    QVariantList chapters = readChapterTrack(d, moov, file);
    if (chapters.size() < 2)
        chapters = readChpl(d, moov);
    return chapters.size() >= 2 ? chapters : QVariantList();
}
