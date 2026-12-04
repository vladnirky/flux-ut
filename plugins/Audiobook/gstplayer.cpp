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

#include "gstplayer.h"

#include <QDebug>
#include <gst/gst.h>

namespace {
// From GstPlayFlags (not exported in a public header)
const int PLAY_FLAG_AUDIO = 0x00000002;
const int PLAY_FLAG_SOFT_VOLUME = 0x00000010;

const int POLL_INTERVAL_MS = 100;
}

GstPlayer::GstPlayer(QObject *parent)
    : QObject(parent)
{
    if (!gst_is_initialized())
        gst_init(nullptr, nullptr);

    m_pollTimer.setInterval(POLL_INTERVAL_MS);
    connect(&m_pollTimer, &QTimer::timeout, this, &GstPlayer::poll);
}

GstPlayer::~GstPlayer()
{
    unload();
}

GstElement *GstPlayer::createAudioSink()
{
    // Override for tests, e.g. AUDIOBOOK_AUDIO_SINK="fakesink sync=true".
    const QByteArray custom = qgetenv("AUDIOBOOK_AUDIO_SINK");
    if (!custom.isEmpty())
        return gst_parse_bin_from_description(custom.constData(), TRUE, nullptr);

    // Same sink and role media-hub uses, so the stream is routed and
    // volume-controlled like any other media playback on the phone.
    GstElement *sink = gst_element_factory_make("pulsesink", "audio-sink");
    if (sink) {
        GstStructure *props = gst_structure_from_string(
            "props,media.role=multimedia,application.name=flux", nullptr);
        if (props) {
            g_object_set(sink, "stream-properties", props, nullptr);
            gst_structure_free(props);
        }
        return sink;
    }
    qWarning() << "pulsesink unavailable, falling back to autoaudiosink";
    return gst_element_factory_make("autoaudiosink", "audio-sink");
}

void GstPlayer::load(const QUrl &url, qint64 startMs, double rate, bool autoplay)
{
    unload();

    m_pipeline = gst_element_factory_make("playbin", "audiobook-player");
    if (!m_pipeline) {
        Q_EMIT errorOccurred(QStringLiteral("GStreamer playbin is not available"));
        return;
    }

    const QByteArray uri = url.toEncoded();
    // Audio only: embedded cover art must not spawn a video sink window.
    g_object_set(m_pipeline,
                 "uri", uri.constData(),
                 "flags", PLAY_FLAG_AUDIO | PLAY_FLAG_SOFT_VOLUME,
                 nullptr);

    GstElement *scaletempo = gst_element_factory_make("scaletempo", "tempo");
    m_hasScaletempo = scaletempo != nullptr;
    if (scaletempo)
        g_object_set(m_pipeline, "audio-filter", scaletempo, nullptr);
    else
        qWarning() << "scaletempo unavailable: speed changes will alter pitch";

    if (GstElement *sink = createAudioSink())
        g_object_set(m_pipeline, "audio-sink", sink, nullptr);

    m_bus = gst_element_get_bus(m_pipeline);
    m_rate = rate;
    m_wantPlaying = autoplay;
    m_prerolled = false;
    m_pendingSeekMs = qMax<qint64>(0, startMs);
    m_positionMs = m_pendingSeekMs;
    m_durationMs = 0;

    gst_element_set_state(m_pipeline, GST_STATE_PAUSED);
    m_pollTimer.start();

    Q_EMIT positionChanged(m_positionMs);
    Q_EMIT playingChanged(m_wantPlaying);
}

void GstPlayer::unload()
{
    m_pollTimer.stop();
    if (m_pipeline) {
        gst_element_set_state(m_pipeline, GST_STATE_NULL);
        gst_object_unref(m_pipeline);
        m_pipeline = nullptr;
    }
    if (m_bus) {
        gst_object_unref(m_bus);
        m_bus = nullptr;
    }
    m_prerolled = false;
    m_pendingSeekMs = -1;
    if (m_wantPlaying) {
        m_wantPlaying = false;
        Q_EMIT playingChanged(false);
    }
}

void GstPlayer::play()
{
    if (!m_pipeline)
        return;
    if (!m_wantPlaying) {
        m_wantPlaying = true;
        Q_EMIT playingChanged(true);
    }
    if (m_prerolled)
        gst_element_set_state(m_pipeline, GST_STATE_PLAYING);
}

void GstPlayer::pause()
{
    if (!m_pipeline)
        return;
    if (m_wantPlaying) {
        m_wantPlaying = false;
        Q_EMIT playingChanged(false);
    }
    updatePosition();
    gst_element_set_state(m_pipeline, GST_STATE_PAUSED);
}

void GstPlayer::seek(qint64 ms)
{
    ms = qMax<qint64>(0, ms);
    if (m_durationMs > 0)
        ms = qMin(ms, m_durationMs);
    m_positionMs = ms;
    Q_EMIT positionChanged(ms);

    if (!m_prerolled) {
        m_pendingSeekMs = ms;
        return;
    }
    applySeek(ms);
}

void GstPlayer::setRate(double rate)
{
    rate = qBound(0.25, rate, 4.0);
    if (qFuzzyCompare(rate, m_rate))
        return;
    m_rate = rate;
    if (!m_prerolled)
        return;
    // A rate change is a seek to the current position with the new rate.
    updatePosition();
    applySeek(m_positionMs);
}

void GstPlayer::applySeek(qint64 ms)
{
    const gboolean ok = gst_element_seek(
        m_pipeline, m_rate, GST_FORMAT_TIME,
        GstSeekFlags(GST_SEEK_FLAG_FLUSH | GST_SEEK_FLAG_ACCURATE),
        GST_SEEK_TYPE_SET, ms * GST_MSECOND,
        GST_SEEK_TYPE_NONE, GST_CLOCK_TIME_NONE);
    if (!ok)
        qWarning() << "Seek to" << ms << "ms at rate" << m_rate << "failed";
}

void GstPlayer::updatePosition()
{
    if (!m_pipeline || !m_prerolled)
        return;
    gint64 pos = 0;
    if (gst_element_query_position(m_pipeline, GST_FORMAT_TIME, &pos) && pos >= 0) {
        const qint64 ms = pos / GST_MSECOND;
        if (ms != m_positionMs) {
            m_positionMs = ms;
            Q_EMIT positionChanged(ms);
        }
    }
}

void GstPlayer::poll()
{
    if (!m_bus)
        return;
    while (GstMessage *msg = gst_bus_pop(m_bus)) {
        handleMessage(msg);
        gst_message_unref(msg);
        if (!m_bus) // unloaded from a signal handler
            return;
    }
    if (m_wantPlaying)
        updatePosition();
}

void GstPlayer::handleMessage(GstMessage *msg)
{
    switch (GST_MESSAGE_TYPE(msg)) {
    case GST_MESSAGE_ASYNC_DONE: {
        if (!m_prerolled) {
            m_prerolled = true;
            gint64 dur = 0;
            if (gst_element_query_duration(m_pipeline, GST_FORMAT_TIME, &dur) && dur > 0) {
                m_durationMs = dur / GST_MSECOND;
                Q_EMIT durationChanged(m_durationMs);
            }
            if (m_pendingSeekMs > 0 || !qFuzzyCompare(m_rate, 1.0))
                applySeek(qMax<qint64>(0, m_pendingSeekMs));
            m_pendingSeekMs = -1;
            if (m_wantPlaying)
                gst_element_set_state(m_pipeline, GST_STATE_PLAYING);
        }
        break;
    }
    case GST_MESSAGE_DURATION_CHANGED: {
        gint64 dur = 0;
        if (gst_element_query_duration(m_pipeline, GST_FORMAT_TIME, &dur) && dur > 0) {
            m_durationMs = dur / GST_MSECOND;
            Q_EMIT durationChanged(m_durationMs);
        }
        break;
    }
    case GST_MESSAGE_EOS:
        m_wantPlaying = false;
        Q_EMIT playingChanged(false);
        Q_EMIT endOfStream();
        break;
    case GST_MESSAGE_ERROR: {
        GError *err = nullptr;
        gchar *debug = nullptr;
        gst_message_parse_error(msg, &err, &debug);
        const QString message = err ? QString::fromUtf8(err->message) : QStringLiteral("Unknown error");
        qWarning() << "GStreamer error:" << message << (debug ? debug : "");
        g_clear_error(&err);
        g_free(debug);
        if (m_wantPlaying) {
            m_wantPlaying = false;
            Q_EMIT playingChanged(false);
        }
        Q_EMIT errorOccurred(message);
        break;
    }
    default:
        break;
    }
}
