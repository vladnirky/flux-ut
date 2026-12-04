pragma Singleton
import QtQuick 2.12
import Lomiri.Components 1.3

// One place for the look of the app: cover-first, one turquoise accent, dark or light.
QtObject {
    // Follows the system theme (set from Main.qml): dark = SuruDark,
    // light = Ambiance.
    property bool dark: true

    // Surfaces
    readonly property color background: dark ? "#0F0F12" : "#F7F6F2"
    readonly property color surface: dark ? "#1A1A20" : "#ECEAE4"
    readonly property color surfaceHigh: dark ? "#25252D" : "#E0DED7"
    readonly property color divider: dark ? "#2E2E37" : "#D6D3CB"
    readonly property color track: dark ? "#3A3A44" : "#CFCCC4"   // scrubber background

    // Text
    readonly property color text: dark ? "#F5F5F7" : "#17171B"
    readonly property color textSecondary: dark ? "#A0A0AB" : "#5B5B66"
    readonly property color textTertiary: dark ? "#6C6C78" : "#8A8A94"

    // Accent: a deeper teal on light backgrounds so it stays readable as text.
    readonly property color accent: dark ? "#2CCFC0" : "#00857A"
    readonly property color accentPressed: dark ? "#1FB0A3" : "#006B62"
    readonly property color accentSoft: dark ? "#1F2CCFC0" : "#2400857A"  // selected rows
    readonly property color textOnAccent: dark ? "#06201D" : "#FFFFFF"
    readonly property color danger: dark ? "#FF6B5E" : "#C2362B"   // destructive actions

    // Effects
    readonly property color shadow: dark ? "#B3000000" : "#4D000000"

    // Type scale (density independent)
    readonly property real fontDisplay: units.gu(4)
    readonly property real fontTitle: units.gu(3)
    readonly property real fontHeadline: units.gu(2.4)
    readonly property real fontBody: units.gu(2)
    readonly property real fontCaption: units.gu(1.65)
    readonly property real fontTiny: units.gu(1.4)

    // Spacing on an 8 px grid
    readonly property real s1: units.gu(1)
    readonly property real s2: units.gu(2)
    readonly property real s3: units.gu(3)
    readonly property real s4: units.gu(4)

    readonly property real radius: units.gu(1)
    readonly property real radiusLarge: units.gu(2)

    readonly property int fast: 160
    readonly property int normal: 240

    function formatTime(ms) {
        var total = Math.max(0, Math.floor(ms / 1000))
        var h = Math.floor(total / 3600)
        var m = Math.floor((total % 3600) / 60)
        var s = total % 60
        function pad(n) { return n < 10 ? "0" + n : "" + n }
        return h > 0 ? h + ":" + pad(m) + ":" + pad(s) : m + ":" + pad(s)
    }

    function formatSize(bytes) {
        if (bytes >= 1024 * 1024 * 1024)
            return i18n.tr("%1 GB").arg((bytes / (1024 * 1024 * 1024)).toFixed(1))
        return i18n.tr("%1 MB").arg(Math.max(0, Math.round(bytes / (1024 * 1024))))
    }

    function formatDuration(ms) {
        var minutes = Math.round(Math.max(0, ms) / 60000)
        var h = Math.floor(minutes / 60)
        var m = minutes % 60
        if (h > 0)
            return m > 0 ? i18n.tr("%1h %2m").arg(h).arg(m) : i18n.tr("%1h").arg(h)
        return i18n.tr("%1m").arg(m)
    }

    function formatRate(rate) {
        var r = Math.round(rate * 100) / 100
        return (r % 1 === 0 ? r.toFixed(1) : String(r)) + "×"
    }
}
