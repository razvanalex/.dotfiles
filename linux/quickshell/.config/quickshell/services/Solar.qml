pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import QtPositioning

import qs.modules.common

/**
 * Sun-based schedule shared by the dark theme and the night light.
 * Pure astronomy (NOAA/Meeus formulas): no network, no extra dependency, recomputed
 * once per day. `darkFromMinute` is the moment the sun drops below the configured
 * elevation (civil twilight, -6°, by default), `darkToMinute` the moment it comes
 * back up — both as minutes of the local day, so they follow the season and DST on
 * their own. Position comes from geoclue via QtPositioning; the configured
 * latitude/longitude is only a fallback for machines without a location service.
 */
Singleton {
    id: root

    readonly property var cfg: Config.options?.light?.solar
    readonly property bool enabled: cfg?.enable ?? true
    readonly property bool useGps: cfg?.useGps ?? true
    readonly property real elevation: cfg?.elevation ?? -6

    property real latitude: cfg?.latitude ?? 0
    property real longitude: cfg?.longitude ?? 0
    property bool gpsValid: false
    property bool gpsAvailable: true

    property int darkFromMinute: -1
    property int darkToMinute: -1
    property string polarState: "" // "" | "day" | "night" (sun never crosses the elevation)

    readonly property bool hasPosition: gpsValid || (latitude !== 0 || longitude !== 0)
    readonly property bool alwaysDark: polarState === "night" // sun never rises above the elevation today
    readonly property bool neverDark: polarState === "day" // sun never drops below it
    readonly property bool valid: enabled && hasPosition
            && (polarState !== "" || (darkFromMinute >= 0 && darkToMinute >= 0))
    readonly property string darkFromText: formatMinute(darkFromMinute)
    readonly property string darkToText: formatMinute(darkToMinute)

    property string lastComputedKey: ""

    Component.onCompleted: root.refresh()
    onEnabledChanged: root.refresh()
    onUseGpsChanged: root.refresh()
    onElevationChanged: root.refresh()
    onLatitudeChanged: root.refresh()
    onLongitudeChanged: root.refresh()

    function formatMinute(minute) {
        if (minute < 0) return "--:--";
        const total = Math.round(minute) % 1440;
        const hour = Math.floor(total / 60);
        const rest = total % 60;
        return `${hour < 10 ? "0" : ""}${hour}:${rest < 10 ? "0" : ""}${rest}`;
    }

    function describe() {
        if (!root.enabled) return Translation.tr("Sun schedule off");
        if (!root.hasPosition) return Translation.tr("No location yet");
        if (root.alwaysDark) return Translation.tr("Sun stays below the threshold all day");
        if (root.neverDark) return Translation.tr("Sun never goes below the threshold");
        return Translation.tr("Dark %1 → %2").arg(root.darkFromText).arg(root.darkToText);
    }

    function refresh() {
        if (!root.enabled || !root.hasPosition) {
            root.darkFromMinute = -1;
            root.darkToMinute = -1;
            root.polarState = "";
            root.lastComputedKey = "";
            return;
        }
        const now = new Date();
        const key = `${now.getFullYear()}-${now.getMonth() + 1}-${now.getDate()}-${root.elevation}-${root.latitude.toFixed(3)}-${root.longitude.toFixed(3)}`;
        if (key === root.lastComputedKey) return;
        const times = computeSunTimes(root.latitude, root.longitude, root.elevation, now);
        root.polarState = times.polar;
        root.darkFromMinute = times.from;
        root.darkToMinute = times.to;
        root.lastComputedKey = key;
    }

    // Minutes of the local day, so the wrap-around logic stays in one place.
    function julianDay(year, month, day) {
        let y = year, m = month;
        if (m <= 2) {
            y -= 1;
            m += 12;
        }
        const a = Math.floor(y / 100);
        const b = 2 - a + Math.floor(a / 4);
        return Math.floor(365.25 * (y + 4716)) + Math.floor(30.6001 * (m + 1)) + day + b - 1524.5;
    }

    // Solar declination (degrees) and equation of time (minutes) for a Julian day.
    function solarParams(jd) {
        const rad = Math.PI / 180;
        const t = (jd - 2451545.0) / 36525.0;
        const l0 = (280.46646 + t * (36000.76983 + t * 0.0003032)) % 360;
        const m = 357.52911 + t * (35999.05029 - 0.0001537 * t);
        const e = 0.016708634 - t * (0.000042037 + 0.0000001267 * t);
        const center = Math.sin(m * rad) * (1.914602 - t * (0.004817 + 0.000014 * t))
                + Math.sin(2 * m * rad) * (0.019993 - 0.000101 * t)
                + Math.sin(3 * m * rad) * 0.000289;
        const omega = 125.04 - 1934.136 * t;
        const lambda = l0 + center - 0.00569 - 0.00478 * Math.sin(omega * rad);
        const epsilon0 = 23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60;
        const epsilon = epsilon0 + 0.00256 * Math.cos(omega * rad);
        const declination = Math.asin(Math.sin(epsilon * rad) * Math.sin(lambda * rad)) / rad;
        const y = Math.pow(Math.tan(epsilon * rad / 2), 2);
        const eqTime = 4 / rad * (y * Math.sin(2 * l0 * rad) - 2 * e * Math.sin(m * rad)
                + 4 * e * y * Math.sin(m * rad) * Math.cos(2 * l0 * rad)
                - 0.5 * y * y * Math.sin(4 * l0 * rad) - 1.25 * e * e * Math.sin(2 * m * rad));
        return { declination: declination, eqTime: eqTime };
    }

    /** { from: sunset minute, to: sunrise minute, polar: "" | "day" | "night" } */
    function computeSunTimes(lat, lon, elev, date) {
        const rad = Math.PI / 180;
        const jd = julianDay(date.getFullYear(), date.getMonth() + 1, date.getDate());
        let params = solarParams(jd + 0.5);
        let sunriseUtc = -1, sunsetUtc = -1;
        for (let i = 0; i < 2; i++) { // second pass evaluates the declination at the found time
            const cosHourAngle = (Math.cos((90 - elev) * rad) - Math.sin(lat * rad) * Math.sin(params.declination * rad))
                    / (Math.cos(lat * rad) * Math.cos(params.declination * rad));
            if (cosHourAngle > 1) return { from: -1, to: -1, polar: "night" };
            if (cosHourAngle < -1) return { from: -1, to: -1, polar: "day" };
            const hourAngle = Math.acos(cosHourAngle) / rad;
            sunriseUtc = 720 - 4 * (lon + hourAngle) - params.eqTime;
            sunsetUtc = 720 - 4 * (lon - hourAngle) - params.eqTime;
            params = solarParams(jd + (sunriseUtc + sunsetUtc) / 2880);
        }
        const timezone = -new Date(date.getFullYear(), date.getMonth(), date.getDate(), 12).getTimezoneOffset();
        const normalize = minute => ((Math.round(minute + timezone) % 1440) + 1440) % 1440;
        return { from: normalize(sunsetUtc), to: normalize(sunriseUtc), polar: "" };
    }

    Timer {
        interval: 10 * 60 * 1000
        running: root.enabled && root.hasPosition
        repeat: true
        onTriggered: root.refresh()
    }

    PositionSource {
        id: positionSource
        updateInterval: 15 * 60 * 1000
        active: root.enabled && root.useGps

        onPositionChanged: {
            if (position.latitudeValid && position.longitudeValid) {
                root.gpsValid = true;
                root.gpsAvailable = true;
                root.latitude = position.coordinate.latitude;
                root.longitude = position.coordinate.longitude;
                root.refresh();
            }
        }

        onValidityChanged: {
            if (!valid) {
                root.gpsAvailable = false;
                console.warn("[Solar] No location service available, using the configured coordinates.");
            }
        }
    }
}
