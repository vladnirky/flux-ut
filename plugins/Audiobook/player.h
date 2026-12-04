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

#ifndef AUDIOBOOK_PLAYER_H
#define AUDIOBOOK_PLAYER_H

#include <QObject>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include <QVector>

#include "gstplayer.h"

class Library;
class WakeLock;

/*
 * Plays one book at a time. A book may consist of many files; all
 * positions exposed to QML are book-wide milliseconds so the UI never
 * has to care about file boundaries.
 */
class Player : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool hasBook READ hasBook NOTIFY bookChanged)
    Q_PROPERTY(QString bookId READ bookId NOTIFY bookChanged)
    Q_PROPERTY(QString title READ title NOTIFY bookChanged)
    Q_PROPERTY(QString author READ author NOTIFY bookChanged)
    Q_PROPERTY(QString cover READ cover NOTIFY bookChanged)
    Q_PROPERTY(QVariantList chapters READ chapters NOTIFY bookChanged)
    Q_PROPERTY(qint64 durationMs READ durationMs NOTIFY durationChanged)
    Q_PROPERTY(qint64 positionMs READ positionMs NOTIFY positionChanged)
    Q_PROPERTY(bool playing READ playing NOTIFY playingChanged)
    Q_PROPERTY(double rate READ rate WRITE setRate NOTIFY rateChanged)
    Q_PROPERTY(bool pitchCorrection READ pitchCorrection NOTIFY playingChanged)
    Q_PROPERTY(int chapterIndex READ chapterIndex NOTIFY chapterChanged)
    Q_PROPERTY(QString chapterTitle READ chapterTitle NOTIFY chapterChanged)
    Q_PROPERTY(qint64 chapterStartMs READ chapterStartMs NOTIFY chapterChanged)
    Q_PROPERTY(qint64 chapterDurationMs READ chapterDurationMs NOTIFY chapterChanged)
    Q_PROPERTY(int sleepMode READ sleepMode NOTIFY sleepChanged)
    Q_PROPERTY(qint64 sleepRemainingMs READ sleepRemainingMs NOTIFY sleepChanged)
    Q_PROPERTY(QString errorString READ errorString NOTIFY errorChanged)

public:
    // sleepMode values
    enum SleepMode { SleepOff = 0, SleepTimed = 1, SleepEndOfChapter = 2 };
    Q_ENUM(SleepMode)

    explicit Player(Library *library, QObject *parent = nullptr);
    ~Player();

    bool hasBook() const { return !m_bookId.isEmpty(); }
    QString bookId() const { return m_bookId; }
    QString title() const { return m_title; }
    QString author() const { return m_author; }
    QString cover() const { return m_cover; }
    QVariantList chapters() const { return m_chapters; }
    qint64 durationMs() const;
    qint64 positionMs() const;
    bool playing() const { return m_engine.isPlaying(); }
    double rate() const { return m_rate; }
    void setRate(double rate);
    bool pitchCorrection() const { return m_engine.pitchCorrection(); }
    int chapterIndex() const { return m_chapterIndex; }
    QString chapterTitle() const;
    qint64 chapterStartMs() const;
    qint64 chapterDurationMs() const;
    int sleepMode() const { return m_sleepMode; }
    qint64 sleepRemainingMs() const;
    QString errorString() const { return m_error; }

    Q_INVOKABLE void open(const QString &bookId, bool autoplay);
    Q_INVOKABLE void close();
    Q_INVOKABLE void play();
    Q_INVOKABLE void pause();
    Q_INVOKABLE void toggle();
    Q_INVOKABLE void seek(qint64 bookMs);
    Q_INVOKABLE void skip(qint64 deltaMs);
    Q_INVOKABLE void previousChapter();
    Q_INVOKABLE void nextChapter();
    Q_INVOKABLE void jumpToChapter(int index);
    Q_INVOKABLE void setSleepTimer(int minutes);
    Q_INVOKABLE void sleepAtEndOfChapter();
    Q_INVOKABLE void cancelSleepTimer();
    Q_INVOKABLE void save();

Q_SIGNALS:
    void bookChanged();
    void durationChanged();
    void positionChanged();
    void playingChanged();
    void rateChanged();
    void chapterChanged();
    void sleepChanged();
    void errorChanged();
    void bookFinished();

private:
    void loadFile(int index, qint64 startMs, bool autoplay);
    void refreshBook();
    void onEnginePosition();
    void onEngineDuration(qint64 ms);
    void onEndOfStream();
    void onEngineError(const QString &message);
    void updateChapter();
    void checkSleep();
    void setError(const QString &message);
    qint64 fileOffset(int index) const;

    Library *m_library;
    GstPlayer m_engine;
    WakeLock *m_wakeLock;
    QTimer m_saveTimer;
    QTimer m_sleepTimer;

    QString m_bookId;
    QString m_title;
    QString m_author;
    QString m_cover;
    QStringList m_files;
    QVector<qint64> m_durations;
    QVariantList m_chapters;
    int m_fileIndex = 0;
    int m_chapterIndex = -1;
    double m_rate = 1.0;
    bool m_finished = false;

    int m_sleepMode = SleepOff;
    qint64 m_sleepDeadline = 0;  // msecs since epoch for SleepTimed
    qint64 m_sleepChapterEnd = 0; // book ms for SleepEndOfChapter
    QString m_error;
};

#endif
