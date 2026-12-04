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

#ifndef AUDIOBOOK_GSTPLAYER_H
#define AUDIOBOOK_GSTPLAYER_H

#include <QObject>
#include <QTimer>
#include <QUrl>

typedef struct _GstElement GstElement;
typedef struct _GstBus GstBus;
typedef struct _GstMessage GstMessage;

/*
 * Plays a single audio file in-process with GStreamer.
 *
 * Ubuntu Touch's media-hub (the backend behind QtMultimedia) ignores
 * playbackRate, so we drive playbin ourselves and insert scaletempo as
 * audio-filter. The rate is applied with a flushing seek, which keeps
 * the pitch unchanged thanks to scaletempo.
 */
class GstPlayer : public QObject {
    Q_OBJECT

public:
    explicit GstPlayer(QObject *parent = nullptr);
    ~GstPlayer();

    // Loads a file and seeks to startMs once prerolled. Playback starts
    // automatically when autoplay is true.
    void load(const QUrl &url, qint64 startMs, double rate, bool autoplay);
    void unload();

    void play();
    void pause();
    void seek(qint64 ms);
    void setRate(double rate);

    bool isPlaying() const { return m_wantPlaying; }
    bool isLoaded() const { return m_pipeline != nullptr; }
    qint64 position() const { return m_positionMs; }
    qint64 duration() const { return m_durationMs; }
    double rate() const { return m_rate; }
    bool pitchCorrection() const { return m_hasScaletempo; }

Q_SIGNALS:
    void positionChanged(qint64 ms);
    void durationChanged(qint64 ms);
    void playingChanged(bool playing);
    void endOfStream();
    void errorOccurred(const QString &message);

private:
    void poll();
    void handleMessage(GstMessage *msg);
    void applySeek(qint64 ms);
    void updatePosition();
    GstElement *createAudioSink();

    GstElement *m_pipeline = nullptr;
    GstBus *m_bus = nullptr;
    QTimer m_pollTimer;

    bool m_prerolled = false;
    bool m_wantPlaying = false;
    bool m_hasScaletempo = false;
    qint64 m_pendingSeekMs = -1;
    qint64 m_positionMs = 0;
    qint64 m_durationMs = 0;
    double m_rate = 1.0;
};

#endif
