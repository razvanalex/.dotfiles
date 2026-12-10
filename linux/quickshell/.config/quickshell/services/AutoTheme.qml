pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.common

/**
 * Scheduled dark/light theme. The window is the night light's window, so one
 * schedule drives both unless `followNightLight` is turned off.
 * Switching only happens when the schedule crosses a boundary, so a manual
 * toggle of the bar button survives until the next boundary instead of being
 * fought back a minute later.
 */
Singleton {
    id: root

    readonly property var cfg: Config.options?.appearance?.autoTheme
    readonly property bool enabled: cfg?.enable ?? false
    readonly property bool followNightLight: cfg?.followNightLight ?? true
    readonly property bool automatic: enabled && (Config.ready ?? false)

    readonly property int windowStart: followNightLight ? Hyprsunset.windowStart : root.parseTime(cfg?.from ?? "20:00")
    readonly property int windowEnd: followNightLight ? Hyprsunset.windowEnd : root.parseTime(cfg?.to ?? "07:00")
    readonly property bool scheduleAlwaysDark: followNightLight && Hyprsunset.solarAlwaysDark
    readonly property bool scheduleNeverDark: followNightLight && Hyprsunset.solarNeverDark

    property bool wantDark: false // what the schedule says
    property bool appliedDark: false // what the schedule last asked for
    property bool primed: false
    property bool busy: false
    property bool pending: false
    property string lastSwitch: ""

    property int clockMinute: DateTime.clock.minutes
    onClockMinuteChanged: root.evaluate()
    onAutomaticChanged: {
        root.primed = false;
        root.evaluate();
    }
    onWindowStartChanged: root.evaluate()
    onWindowEndChanged: root.evaluate()
    onScheduleAlwaysDarkChanged: root.evaluate()
    onScheduleNeverDarkChanged: root.evaluate()

    readonly property string nextSwitchText: {
        if (!root.automatic || root.scheduleAlwaysDark || root.scheduleNeverDark) return "";
        const next = root.wantDark ? root.windowEnd : root.windowStart;
        if (next < 0) return "";
        const label = root.wantDark ? Translation.tr("Light") : Translation.tr("Dark");
        return `${label} ${root.formatMinute(next)}`;
    }

    readonly property string windowText: {
        if (root.scheduleAlwaysDark) return Translation.tr("dark all day");
        if (root.scheduleNeverDark) return Translation.tr("never dark");
        return `${root.formatMinute(root.windowStart)} → ${root.formatMinute(root.windowEnd)}`;
    }

    function load() {
        root.primed = false;
        root.evaluate();
    }

    function parseTime(value) {
        const parts = String(value).split(":");
        const hours = Number(parts[0]);
        const minutes = Number(parts[1]);
        return (isNaN(hours) ? 0 : hours) * 60 + (isNaN(minutes) ? 0 : minutes);
    }

    function formatMinute(minute) {
        if (minute < 0) return "--:--";
        const total = ((Math.round(minute) % 1440) + 1440) % 1440;
        const hours = Math.floor(total / 60);
        const minutes = total % 60;
        return `${hours < 10 ? "0" : ""}${hours}:${minutes < 10 ? "0" : ""}${minutes}`;
    }

    function inBetween(time, from, to) {
        if (from === to) return false;
        if (from < to) return time >= from && time < to;
        return time >= from || time < to;
    }

    function evaluate() {
        if (!root.automatic) return;
        const now = DateTime.clock.hours * 60 + DateTime.clock.minutes;
        root.wantDark = root.scheduleAlwaysDark ? true
                : root.scheduleNeverDark ? false
                : root.inBetween(now, root.windowStart, root.windowEnd);
        if (!root.primed) {
            if (!MaterialThemeLoader.colorsLoaded) return; // the palette decides the current mode
            root.primed = true;
            root.appliedDark = root.wantDark;
            root.switchTo(root.wantDark);
            return;
        }
        if (root.wantDark === root.appliedDark) return;
        root.appliedDark = root.wantDark;
        root.switchTo(root.wantDark);
    }

    function switchTo(dark) {
        if (Appearance.m3colors.darkmode === dark) {
            root.lastSwitch = `${dark ? "dark" : "light"} already active`;
            return;
        }
        if (root.busy) {
            root.pending = true;
            return;
        }
        root.busy = true;
        root.lastSwitch = `${dark ? "dark" : "light"} at ${DateTime.time}`;
        switcher.command = [Directories.wallpaperSwitchScriptPath, "--mode", dark ? "dark" : "light", "--noswitch"];
        switcher.running = true;
    }

    function toggleAutomatic() {
        if (!Config.options?.appearance?.autoTheme) return;
        Config.options.appearance.autoTheme.enable = !Config.options.appearance.autoTheme.enable;
    }

    function describe() {
        const parts = [
            root.automatic ? "enabled" : "disabled",
            root.followNightLight ? "follows the night light window" : "own window",
            `window ${root.windowText}`,
            `now ${Appearance.m3colors.darkmode ? "dark" : "light"}`,
        ];
        if (root.nextSwitchText.length > 0) parts.push(`next ${root.nextSwitchText}`);
        if (root.lastSwitch.length > 0) parts.push(`last ${root.lastSwitch}`);
        return parts.join(", ");
    }

    Connections {
        target: MaterialThemeLoader
        function onColorsLoadedChanged() {
            root.evaluate();
        }
    }

    Process {
        id: switcher

        onExited: (exitCode, exitStatus) => {
            root.busy = false;
            if (exitCode !== 0) {
                console.warn(`[AutoTheme] switchwall.sh exited with code ${exitCode}`);
            } else if (Appearance.m3colors.darkmode !== root.appliedDark) {
                console.warn(`[AutoTheme] palette did not follow: darkmode is ${Appearance.m3colors.darkmode}, wanted ${root.appliedDark}`);
            }
            if (root.pending) {
                root.pending = false;
                root.switchTo(root.wantDark);
            }
        }
    }

    IpcHandler {
        target: "autotheme"

        function status(): string {
            return root.describe();
        }

        function toggle(): string {
            root.toggleAutomatic();
            return root.describe();
        }

        function enable(): string {
            if (Config.options?.appearance?.autoTheme) Config.options.appearance.autoTheme.enable = true;
            return root.describe();
        }

        function disable(): string {
            if (Config.options?.appearance?.autoTheme) Config.options.appearance.autoTheme.enable = false;
            return root.describe();
        }

        function evaluate(): string {
            root.load();
            return root.describe();
        }
    }
}
