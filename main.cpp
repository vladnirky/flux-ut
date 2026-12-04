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

#include <QGuiApplication>
#include <QCoreApplication>
#include <QUrl>
#include <QString>
#include <QQuickView>
#include <QColor>
#include <QDir>
#include <QImage>
#include <QQmlContext>
#include <QQmlEngine>

// Debug aid: with AUDIOBOOK_SHOTS=<dir> set, Main.qml runs a scripted tour
// through all screens and saves a screenshot of each (see DebugTour.qml).
class ScreenshotHelper : public QObject {
    Q_OBJECT
public:
    ScreenshotHelper(QQuickView *view, const QString &dir) : m_view(view), m_dir(dir) {}
    Q_INVOKABLE void grab(const QString &name)
    {
        QDir().mkpath(m_dir);
        m_view->grabWindow().save(m_dir + QLatin1Char('/') + name + QStringLiteral(".png"));
    }
private:
    QQuickView *m_view;
    QString m_dir;
};

int main(int argc, char *argv[])
{
    QGuiApplication *app = new QGuiApplication(argc, (char**)argv);
    app->setApplicationName("flux.wthskll");

    QQuickView *view = new QQuickView();
    view->setColor(QColor("#0F0F12"));
    const QString shotDir = qEnvironmentVariable("AUDIOBOOK_SHOTS");
    view->rootContext()->setContextProperty(QStringLiteral("debugShots"),
        shotDir.isEmpty() ? nullptr : new ScreenshotHelper(view, shotDir));
    view->setSource(QUrl("qrc:/Main.qml"));
    view->setResizeMode(QQuickView::SizeRootObjectToView);
    view->show();

    return app->exec();
}

#include "main.moc"
