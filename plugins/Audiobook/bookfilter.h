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

#ifndef AUDIOBOOK_BOOKFILTER_H
#define AUDIOBOOK_BOOKFILTER_H

#include <QSortFilterProxyModel>
#include <QStringList>

/*
 * The Library filtered by a search query. Every word of the query has to
 * appear in the title or the author; case and accents are ignored, so
 * "muller" finds "Müller". An empty query lets everything through.
 *
 * Sorted by "last listened": the most recently played book comes first,
 * books never played follow in library (folder) order.
 */
class BookFilter : public QSortFilterProxyModel {
    Q_OBJECT
    Q_PROPERTY(QString query READ query WRITE setQuery NOTIFY queryChanged)
    Q_PROPERTY(int count READ count NOTIFY countChanged)

public:
    explicit BookFilter(QObject *parent = nullptr);

    QString query() const { return m_query; }
    void setQuery(const QString &query);
    int count() const { return rowCount(); }

    static QString fold(const QString &text);

Q_SIGNALS:
    void queryChanged();
    void countChanged();

protected:
    bool filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const override;
    bool lessThan(const QModelIndex &left, const QModelIndex &right) const override;

private:
    QString m_query;
    QStringList m_words;
};

#endif
