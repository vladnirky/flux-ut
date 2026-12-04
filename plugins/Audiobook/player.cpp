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

#include "player.h"
#include "library.h"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDateTime>
#include <QDebug>
#include <QFileInfo>
#include <QUrl>

#include <cmath>

namespace {
const int SAVE_INTERVAL_MS = 5000;
const qint64 RESUME_REWIND_MS = 2000;
const qint64 PREVIOUS_CHAPTER_THRESHOLD_MS = 3000;
const double MIN_RATE = 0.5;
const double MAX_RATE = 3.0;
}

/*
 * Keeps the system awake while playing, like media-hub does, by asking
 * repowerd for the "active" system state. A confined app may not be
 * allowed to talk to repowerd; failures are logged and otherwise ignored.
 */
class WakeLock {
public:
    void acquire()
    {
        if (m_requested)
            return;
        m_requested = true;
        QDBusMessage msg = QDBusMessage::createMethodCall(
            QStringLiteral("com.lomiri.Repowerd"), QStringLiteral("/com/lomiri/Repowerd"),
            QStringLiteral("com.lomiri.Repowerd"), QStringLiteral("requestSysState"));
        msg << QStringLiteral("audiobook-playback") << int(1);
        auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(msg));
        QObject::connect(watcher, &QDBusPendingCallWatcher::finished, [this](QDBusPendingCallWatcher *w) {
            QDBusPendingReply<QString> reply = *w;
            if (reply.isError()) {
                qWarning() << "Wakelock request failed:" << reply.error().message();
                m_requested = false;
            } else {
                m_cookie = reply.value();
                if (!m_requested) // released while the request was in flight
                    clear();
            }
            w->deleteLater();
        });
    }

    void release()
    {
        m_requested = false;
        clear();
    }

private:
    void clear()
    {
        if (m_cookie.isEmpty())
            return;
        QDBusMessage msg = QDBusMessage::createMethodCall(
            QStringLiteral("com.lomiri.Repowerd"), QStringLiteral("/com/lomiri/Repowerd"),
            QStringLiteral("com.lomiri.Repowerd"), QStringLiteral("clearSysState"));
        msg << m_cookie;
        QDBusConnection::systemBus().asyncCall(msg);
        m_cookie.clear();
    }

    bool m_requested = false;
    QString m_cookie;
};

Player::Player(Library *library, QObject *parent)
    : QObject(parent)
    , m_library(library)
    , m_wakeLock(new WakeLock)
{
    m_saveTimer.setInterval(SAVE_INTERVAL_MS);
    connect(&m_saveTimer, &QTimer::timeout, this, &Player::save);

    m_sleepTimer.setInterval(1000);
    connect(&m_sleepTimer, &QTimer::timeout, this, &Player::checkSleep);

    connect(&m_engine, &GstPlayer::positionChanged, this, &Player::onEnginePosition);
    connect(&m_engine, &GstPlayer::durationChanged, this, &Player::onEngineDuration);
    connect(&m_engine, &GstPlayer::endOfStream, this, &Player::onEndOfStream);
    connect(&m_engine, &GstPlayer::errorOccurred, this, &Player::onEngineError);
    connect(&m_engine, &GstPlayer::playingChanged, this, [this](bool playing) {
        if (playing) {
            // Move the book to the top of "last listened" right away.
            m_library->touch(m_bookId);
            m_saveTimer.start();
            m_wakeLock->acquire();
        } else {
            m_saveTimer.stop();
            m_wakeLock->release();
        }
        Q_EMIT playingChanged();
    });

    connect(m_library, &Library::bookUpdated, this, [this](const QString &id) {
        if (id == m_bookId)
            refreshBook();
    });
    connect(m_library, &QAbstractItemModel::modelReset, this, &Player::refreshBook);
    connect(QCoreApplication::instance(), &QCoreApplication::aboutToQuit, this, &Player::save);
}

Player::~Player()
{
    save();
    m_wakeLock->release();
    delete m_wakeLock;
}

qint64 Player::fileOffset(int index) const
{
    qint64 offset = 0;
    for (int i = 0; i < index && i < m_durations.size(); ++i)
        offset += m_durations.at(i);
    return offset;
}

qint64 Player::durationMs() const
{
    qint64 total = 0;
    for (qint64 d : m_durations)
        total += d;
    return total;
}

qint64 Player::positionMs() const
{
    if (!hasBook())
        return 0;
    return fileOffset(m_fileIndex) + m_engine.position();
}

void Player::setRate(double rate)
{
    rate = qBound(MIN_RATE, std::round(rate * 20.0) / 20.0, MAX_RATE);
    if (qFuzzyCompare(rate, m_rate))
        return;
    m_rate = rate;
    m_engine.setRate(rate);
    m_library->setDefaultRate(rate);
    Q_EMIT rateChanged();
    save();
}

QString Player::chapterTitle() const
{
    return m_chapters.value(m_chapterIndex).toMap().value(QStringLiteral("title")).toString();
}

qint64 Player::chapterStartMs() const
{
    return m_chapters.value(m_chapterIndex).toMap().value(QStringLiteral("startMs")).toLongLong();
}

qint64 Player::chapterDurationMs() const
{
    return m_chapters.value(m_chapterIndex).toMap().value(QStringLiteral("durationMs")).toLongLong();
}

qint64 Player::sleepRemainingMs() const
{
    switch (m_sleepMode) {
    case SleepTimed:
        return qMax<qint64>(0, m_sleepDeadline - QDateTime::currentMSecsSinceEpoch());
    case SleepEndOfChapter:
        return qMax<qint64>(0, qint64((m_sleepChapterEnd - positionMs()) / m_rate));
    default:
        return 0;
    }
}

void Player::open(const QString &bookId, bool autoplay)
{
    if (bookId == m_bookId && m_engine.isLoaded()) {
        if (autoplay)
            play();
        return;
    }

    const Book *book = m_library->find(bookId);
    if (!book || book->files.isEmpty())
        return;

    save();
    m_engine.unload();
    setError(QString());

    int fileIndex = book->fileIndex;
    qint64 startMs = book->filePositionMs;
    if (book->finished) {
        fileIndex = 0;
        startMs = 0;
    } else if (startMs > RESUME_REWIND_MS) {
        startMs -= RESUME_REWIND_MS;
    }

    m_bookId = bookId;
    m_rate = book->rate > 0 ? book->rate : m_library->defaultRate();
    m_finished = false;
    m_fileIndex = fileIndex;
    refreshBook();

    Q_EMIT bookChanged();
    Q_EMIT rateChanged();
    loadFile(fileIndex, startMs, autoplay);
}

void Player::close()
{
    save();
    m_engine.unload();
    cancelSleepTimer();
    m_bookId.clear();
    m_files.clear();
    m_durations.clear();
    m_chapters.clear();
    m_chapterIndex = -1;
    Q_EMIT bookChanged();
    Q_EMIT durationChanged();
    Q_EMIT positionChanged();
    Q_EMIT chapterChanged();
}

void Player::refreshBook()
{
    if (m_bookId.isEmpty())
        return;
    const Book *book = m_library->find(m_bookId);
    if (!book) {
        // Book vanished (folder moved or library changed).
        if (!m_engine.isLoaded())
            close();
        return;
    }
    m_title = book->title;
    m_author = book->author;
    m_cover = book->coverPath.isEmpty() ? QString() : QUrl::fromLocalFile(book->coverPath).toString();
    m_files = book->files;
    m_durations = book->durations;
    // The engine knows the real duration of the current file once loaded.
    if (m_fileIndex < m_durations.size() && m_durations.at(m_fileIndex) <= 0 && m_engine.duration() > 0)
        m_durations[m_fileIndex] = m_engine.duration();
    m_chapters = book->chapters;
    Q_EMIT bookChanged();
    Q_EMIT durationChanged();
    updateChapter();
}

void Player::loadFile(int index, qint64 startMs, bool autoplay)
{
    if (index < 0 || index >= m_files.size())
        return;
    m_fileIndex = index;
    const QString path = m_files.at(index);
    if (!QFileInfo::exists(path)) {
        setError(tr("File not found: %1").arg(QFileInfo(path).fileName()));
        return;
    }
    m_engine.load(QUrl::fromLocalFile(path), startMs, m_rate, autoplay);
    Q_EMIT positionChanged();
    updateChapter();
}

void Player::play()
{
    if (!hasBook())
        return;
    if (!m_engine.isLoaded()) {
        loadFile(m_fileIndex, 0, true);
        return;
    }
    if (m_finished) {
        m_finished = false;
        seek(0);
    }
    m_engine.play();
}

void Player::pause()
{
    m_engine.pause();
    save();
}

void Player::toggle()
{
    if (playing())
        pause();
    else
        play();
}

void Player::seek(qint64 bookMs)
{
    if (!hasBook())
        return;
    const qint64 total = durationMs();
    bookMs = qMax<qint64>(0, total > 0 ? qMin(bookMs, total - 500) : bookMs);

    int target = m_fileIndex;
    qint64 offset = 0;
    for (int i = 0; i < m_durations.size(); ++i) {
        const qint64 d = m_durations.at(i);
        if (bookMs < offset + d || i == m_durations.size() - 1) {
            target = i;
            break;
        }
        offset += d;
    }

    m_finished = false;
    if (target == m_fileIndex && m_engine.isLoaded())
        m_engine.seek(bookMs - offset);
    else
        loadFile(target, bookMs - offset, m_engine.isPlaying());
    Q_EMIT positionChanged();
    updateChapter();
    save();
}

void Player::skip(qint64 deltaMs)
{
    seek(positionMs() + deltaMs);
}

void Player::previousChapter()
{
    if (m_chapters.isEmpty()) {
        seek(0);
        return;
    }
    const qint64 intoChapter = positionMs() - chapterStartMs();
    if (intoChapter > PREVIOUS_CHAPTER_THRESHOLD_MS || m_chapterIndex <= 0)
        seek(chapterStartMs());
    else
        jumpToChapter(m_chapterIndex - 1);
}

void Player::nextChapter()
{
    if (m_chapterIndex + 1 < m_chapters.size())
        jumpToChapter(m_chapterIndex + 1);
}

void Player::jumpToChapter(int index)
{
    if (index < 0 || index >= m_chapters.size())
        return;
    seek(m_chapters.at(index).toMap().value(QStringLiteral("startMs")).toLongLong());
}

void Player::setSleepTimer(int minutes)
{
    if (minutes <= 0) {
        cancelSleepTimer();
        return;
    }
    m_sleepMode = SleepTimed;
    m_sleepDeadline = QDateTime::currentMSecsSinceEpoch() + qint64(minutes) * 60000;
    m_sleepTimer.start();
    Q_EMIT sleepChanged();
}

void Player::sleepAtEndOfChapter()
{
    if (m_chapterIndex < 0) {
        cancelSleepTimer();
        return;
    }
    m_sleepMode = SleepEndOfChapter;
    m_sleepChapterEnd = chapterStartMs() + chapterDurationMs();
    m_sleepTimer.start();
    Q_EMIT sleepChanged();
}

void Player::cancelSleepTimer()
{
    m_sleepTimer.stop();
    if (m_sleepMode != SleepOff) {
        m_sleepMode = SleepOff;
        Q_EMIT sleepChanged();
    }
}

void Player::checkSleep()
{
    bool expired = false;
    if (m_sleepMode == SleepTimed)
        expired = QDateTime::currentMSecsSinceEpoch() >= m_sleepDeadline;
    else if (m_sleepMode == SleepEndOfChapter)
        expired = positionMs() >= m_sleepChapterEnd - 250;
    if (expired) {
        pause();
        cancelSleepTimer();
        return;
    }
    Q_EMIT sleepChanged();
}

void Player::save()
{
    if (!hasBook())
        return;
    m_library->saveProgress(m_bookId, m_fileIndex, m_engine.position(), m_rate, m_finished);
}

void Player::onEnginePosition()
{
    Q_EMIT positionChanged();
    updateChapter();
    if (m_sleepMode == SleepEndOfChapter)
        checkSleep();
}

void Player::onEngineDuration(qint64 ms)
{
    if (m_fileIndex < m_durations.size() && m_durations.at(m_fileIndex) <= 0) {
        m_durations[m_fileIndex] = ms;
        Q_EMIT durationChanged();
        m_library->updateFileDuration(m_bookId, m_fileIndex, ms);
    }
}

void Player::onEndOfStream()
{
    if (m_fileIndex + 1 < m_files.size()) {
        loadFile(m_fileIndex + 1, 0, true);
        save();
        return;
    }
    m_finished = true;
    save();
    cancelSleepTimer();
    Q_EMIT bookFinished();
}

void Player::onEngineError(const QString &message)
{
    setError(message);
    save();
}

void Player::updateChapter()
{
    int index = -1;
    const qint64 pos = positionMs();
    for (int i = 0; i < m_chapters.size(); ++i) {
        if (m_chapters.at(i).toMap().value(QStringLiteral("startMs")).toLongLong() <= pos)
            index = i;
        else
            break;
    }
    if (index != m_chapterIndex) {
        m_chapterIndex = index;
        Q_EMIT chapterChanged();
    }
}

void Player::setError(const QString &message)
{
    if (message == m_error)
        return;
    m_error = message;
    Q_EMIT errorChanged();
}
