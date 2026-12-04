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

#include "systemtheme.h"

#include <QFileInfo>
#include <QSettings>
#include <QStandardPaths>

SystemTheme::SystemTheme(QObject *parent)
    : QObject(parent)
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
                        + QStringLiteral("/lomiri-ui-toolkit");
    m_path = dir + QStringLiteral("/theme.ini");

    // System Settings may replace the file instead of writing it in place,
    // which drops the file watch, so watch the directory as well.
    if (QFileInfo::exists(dir))
        m_watcher.addPath(dir);
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, &SystemTheme::reload);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &SystemTheme::reload);
    reload();
}

void SystemTheme::reload()
{
    if (QFileInfo::exists(m_path) && !m_watcher.files().contains(m_path))
        m_watcher.addPath(m_path);

    // No file means the user never changed it: the Lomiri default is light.
    const QSettings ini(m_path, QSettings::IniFormat);
    const QString name = ini.value(QStringLiteral("theme"),
                                   QStringLiteral("Lomiri.Components.Themes.Ambiance")).toString();
    const bool dark = name.contains(QLatin1String("Dark"));
    if (dark != m_dark) {
        m_dark = dark;
        Q_EMIT darkChanged();
    }
}
