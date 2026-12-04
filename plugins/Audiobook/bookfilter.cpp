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

#include "bookfilter.h"
#include "library.h"

BookFilter::BookFilter(QObject *parent)
    : QSortFilterProxyModel(parent)
{
    // Titles and authors arrive asynchronously from the discoverer, so
    // re-check rows whenever their data changes.
    setDynamicSortFilter(true);
    sort(0, Qt::AscendingOrder);

    auto emitCount = [this]() { Q_EMIT countChanged(); };
    connect(this, &QAbstractItemModel::rowsInserted, this, emitCount);
    connect(this, &QAbstractItemModel::rowsRemoved, this, emitCount);
    connect(this, &QAbstractItemModel::modelReset, this, emitCount);
    connect(this, &QAbstractItemModel::layoutChanged, this, emitCount);
}

QString BookFilter::fold(const QString &text)
{
    const QString decomposed = text.normalized(QString::NormalizationForm_KD);
    QString out;
    out.reserve(decomposed.size());
    for (const QChar c : decomposed) {
        if (c.category() == QChar::Mark_NonSpacing)
            continue;
        out.append(c);
    }
    // German ß has no decomposition; fold it so "strasse" matches.
    return out.toCaseFolded().replace(QChar(0x00DF), QLatin1String("ss"));
}

void BookFilter::setQuery(const QString &query)
{
    if (query == m_query)
        return;
    m_query = query;
    m_words = fold(query).split(QLatin1Char(' '), Qt::SkipEmptyParts);
    invalidateFilter();
    Q_EMIT queryChanged();
    Q_EMIT countChanged();
}

bool BookFilter::filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const
{
    if (m_words.isEmpty())
        return true;
    const QModelIndex index = sourceModel()->index(sourceRow, 0, sourceParent);
    const QString haystack = fold(index.data(Library::TitleRole).toString()
                                  + QLatin1Char(' ')
                                  + index.data(Library::AuthorRole).toString());
    for (const QString &word : m_words) {
        if (!haystack.contains(word))
            return false;
    }
    return true;
}

bool BookFilter::lessThan(const QModelIndex &left, const QModelIndex &right) const
{
    const qint64 l = left.data(Library::LastPlayedRole).toLongLong();
    const qint64 r = right.data(Library::LastPlayedRole).toLongLong();
    if (l != r)
        return l > r;               // newer first; never played (0) last
    return left.row() < right.row(); // keep folder order otherwise
}
