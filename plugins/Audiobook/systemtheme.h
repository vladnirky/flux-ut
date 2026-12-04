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

#ifndef AUDIOBOOK_SYSTEMTHEME_H
#define AUDIOBOOK_SYSTEMTHEME_H

#include <QFileSystemWatcher>
#include <QObject>

/*
 * The system-wide light/dark choice (System Settings → Background &
 * Appearance → "Enable dark mode for apps"). It is stored in
 * ~/.config/lomiri-ui-toolkit/theme.ini. Lomiri's own `theme.name` does
 * not reflect it for confined apps (it reports SuruDark regardless), so
 * we read and watch the file ourselves.
 */
class SystemTheme : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool dark READ dark NOTIFY darkChanged)

public:
    explicit SystemTheme(QObject *parent = nullptr);
    bool dark() const { return m_dark; }

Q_SIGNALS:
    void darkChanged();

private:
    void reload();

    QString m_path;
    QFileSystemWatcher m_watcher;
    bool m_dark = true;
};

#endif
