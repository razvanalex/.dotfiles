import qs.modules.common
import qs.modules.common.functions
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

MaterialShape { // App icon
    id: root
    property var appIcon: ""
    property var appName: ""
    property var desktopEntry: ""
    property var summary: ""
    property var urgency: NotificationUrgency.Normal
    property bool isUrgent: urgency === NotificationUrgency.Critical
    property var image: ""
    property real materialIconScale: 0.57
    property real appIconScale: 0.8
    property real smallAppIconScale: 0.49
    property real materialIconSize: implicitSize * materialIconScale
    property real appIconSize: implicitSize * appIconScale
    property real smallAppIconSize: implicitSize * smallAppIconScale

    property bool identityFailed: false
    property bool contentFailed: false
    onImageChanged: contentFailed = false
    onDesktopEntryChanged: identityFailed = false
    onAppIconChanged: identityFailed = false
    onAppNameChanged: identityFailed = false

    implicitSize: 38 * scale
    property list<var> urgentShapes: [
        MaterialShape.Shape.VerySunny,
        MaterialShape.Shape.SoftBurst
    ]
    shape: isUrgent ? urgentShapes[Math.floor(Math.random() * urgentShapes.length)] : MaterialShape.Shape.Circle

    color: isUrgent ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer

    // Sender identity comes from the desktop-entry hint; the app-icon argument is
    // only a fallback (GNOME notificationDaemon, KDE Notification::setDesktopEntry).
    // iconPath(x, true) answers "" for a path or theme name that cannot be
    // resolved, so nothing unresolvable reaches the painter.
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

    // The hint is the desktop file name without the suffix, but senders also pass
    // the full name, and flatpak ids can end in .desktop (org.telegram.desktop).
    readonly property string desktopEntryIcon: {
        if (!root.desktopEntry) return "";
        const stripped = root.desktopEntry.replace(/\.desktop$/, "");
        return checkedIcon(root.desktopEntry) || checkedIcon(stripped)
            || entryIcon(root.desktopEntry) || entryIcon(stripped);
    }

    readonly property string hintIcon: {
        if (!root.appIcon) return "";
        const asName = checkedIcon(root.appIcon);
        if (asName) return asName;
        return entryIcon(root.appIcon);
    }

    readonly property string appNameIcon: {
        if (!root.appName) return "";
        const entry = DesktopEntries.applications.values.find(e => e.name === root.appName);
        return entry && entry.icon ? checkedIcon(entry.icon) : "";
    }

    readonly property string identityIcon: desktopEntryIcon || hintIcon || appNameIcon

    // Notification.image is a provider URL, not a path: image-path becomes
    // image://icon/<path> (a file: URI is forwarded verbatim instead), image-data
    // becomes image://qsimage/<handle>/<rev>.
    function contentSource(src) {
        if (!src) return "";
        if (src.startsWith("image://qsimage/")) return src;
        let path = src;
        if (path.startsWith("image://icon/")) path = path.slice("image://icon/".length);
        if (path.startsWith("file://")) {
            path = path.slice("file://".length);
            try {
                path = decodeURIComponent(path);
            } catch (e) {
                // a literal % in the name is not a valid escape, keep it raw
            }
        }
        if (!path.startsWith("/")) return checkedIcon(path) ? src : "";
        return checkedIcon(path) ? "file://" + path : "";
    }

    readonly property string contentImage: contentSource(root.image)

    readonly property bool showContent: contentImage !== "" && !contentFailed
    readonly property bool showIdentityIcon: !showContent && identityIcon !== "" && !identityFailed
    readonly property bool showGlyph: !showContent && !showIdentityIcon

    Loader {
        id: materialSymbolLoader
        active: root.showGlyph
        anchors.fill: parent
        sourceComponent: MaterialSymbol {
            text: {
                const defaultIcon = NotificationUtils.findSuitableMaterialSymbol("")
                const guessedIcon = NotificationUtils.findSuitableMaterialSymbol(root.summary)
                return (root.urgency == NotificationUrgency.Critical && guessedIcon === defaultIcon) ?
                    "priority_high" : guessedIcon
            }
            anchors.fill: parent
            color: isUrgent ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSecondaryContainer
            iconSize: root.materialIconSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    Loader {
        id: appIconLoader
        active: root.showIdentityIcon
        anchors.centerIn: parent
        sourceComponent: IconImage {
            id: appIconImage
            implicitSize: root.appIconSize
            asynchronous: true
            visible: status === Image.Ready
            source: root.identityIcon
            onStatusChanged: {
                if (status === Image.Error)
                    Qt.callLater(() => { if (root) root.identityFailed = true })
            }
        }
    }
    Loader { // Content image, sender icon as a small badge
        id: notifImageLoader
        active: root.showContent
        anchors.fill: parent
        sourceComponent: Item {
            anchors.fill: parent
            StyledImage {
                id: notifImage
                anchors.fill: parent
                readonly property int size: parent.width

                source: root.contentImage
                fillMode: Image.PreserveAspectCrop
                cache: false
                antialiasing: true
                asynchronous: true
                onStatusChanged: {
                    if (status === Image.Error)
                        Qt.callLater(() => { if (root) root.contentFailed = true })
                }

                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: notifImage.size
                        height: notifImage.size
                        radius: Appearance.rounding.full
                    }
                }
            }
            Loader {
                id: notifImageAppIconLoader
                active: root.identityIcon !== "" && !root.identityFailed
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                sourceComponent: IconImage {
                    implicitSize: root.smallAppIconSize
                    asynchronous: true
                    visible: status === Image.Ready
                    source: root.identityIcon
                    onStatusChanged: {
                        if (status === Image.Error)
                            Qt.callLater(() => { if (root) root.identityFailed = true })
                    }
                }
            }
        }
    }
}
