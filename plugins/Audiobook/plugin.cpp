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

#include <QtQml>

#include "plugin.h"
#include "bookfilter.h"
#include "library.h"
#include "player.h"
#include "systemtheme.h"

namespace {
Library *libraryInstance()
{
    static Library *library = new Library;
    return library;
}

Player *playerInstance()
{
    static Player *player = new Player(libraryInstance());
    return player;
}
}

void AudiobookPlugin::registerTypes(const char *uri)
{
    //@uri Audiobook
    qmlRegisterSingletonType<Library>(uri, 1, 0, "Library", [](QQmlEngine *engine, QJSEngine *) -> QObject * {
        QObject *library = libraryInstance();
        engine->setObjectOwnership(library, QQmlEngine::CppOwnership);
        return library;
    });
    qmlRegisterSingletonType<Player>(uri, 1, 0, "Player", [](QQmlEngine *engine, QJSEngine *) -> QObject * {
        QObject *player = playerInstance();
        engine->setObjectOwnership(player, QQmlEngine::CppOwnership);
        return player;
    });
    qmlRegisterType<BookFilter>(uri, 1, 0, "BookFilter");
    qmlRegisterSingletonType<SystemTheme>(uri, 1, 0, "SystemTheme", [](QQmlEngine *, QJSEngine *) -> QObject * {
        return new SystemTheme;
    });
}
