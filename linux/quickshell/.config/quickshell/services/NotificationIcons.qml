pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // "" when the icon theme or the file cannot resolve the source.
    // iconPath(x, true) runs the same lookup the icon provider does at paint time.
    function checkedIcon(source) {
        if (!source) return "";
        return Quickshell.iconPath(source, true) || "";
    }

    function entryIcon(entryId) {
        if (!entryId) return "";
        const entry = DesktopEntries.applications.values.find(e => e.id === entryId)
            || DesktopEntries.byId(entryId);
        return entry && entry.icon ? checkedIcon(entry.icon) : "";
    }

    // Sender identity, same order as GNOME's notificationDaemon and KDE's
    // Notification::setDesktopEntry: desktop-entry hint, its desktop entry icon,
    // the app-icon argument, then the app name.
    function identityIcon(desktopEntry, appIcon, appName) {
        if (desktopEntry) {
            const stripped = desktopEntry.replace(/\.desktop$/, "");
            const fromEntry = checkedIcon(desktopEntry) || checkedIcon(stripped)
                || entryIcon(desktopEntry) || entryIcon(stripped);
            if (fromEntry) return fromEntry;
        }
        if (appIcon) {
            const fromHint = checkedIcon(appIcon) || entryIcon(appIcon);
            if (fromHint) return fromHint;
        }
        if (appName) {
            const entry = DesktopEntries.applications.values.find(e => e.name === appName);
            if (entry && entry.icon) return checkedIcon(entry.icon);
        }
        return "";
    }

    // Notification.image is a provider URL, not a path: image-path becomes
    // image://icon/<path> (a file: URI is forwarded verbatim), image-data becomes
    // image://qsimage/<handle>/<rev>. Returns a source an Image can load, or "".
    function contentSource(image) {
        if (!image) return "";
        if (image.startsWith("image://qsimage/")) return image;
        let path = image;
        if (path.startsWith("image://icon/")) path = path.slice("image://icon/".length);
        if (path.startsWith("file://")) {
            path = path.slice("file://".length);
            try {
                path = decodeURIComponent(path);
            } catch (e) {
                // a literal % in the name is not an escape, keep it raw
            }
        }
        if (!path.startsWith("/")) return checkedIcon(path) ? image : "";
        return checkedIcon(path) ? "file://" + path : "";
    }
}
