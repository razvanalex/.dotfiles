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

    // Which slot's image failed AFTER being validated (e.g. the file vanished in
    // between). Defensive only: a validated source does not normally error.
    property bool identityFailed: false
    property bool contentFailed: false

    implicitSize: 38 * scale
    property list<var> urgentShapes: [
        MaterialShape.Shape.VerySunny,
        MaterialShape.Shape.SoftBurst
    ]
    shape: isUrgent ? urgentShapes[Math.floor(Math.random() * urgentShapes.length)] : MaterialShape.Shape.Circle

    color: isUrgent ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer

    // === Icon resolution =======================================================
    // Freedesktop notification semantics, same layering as GNOME Shell's
    // notificationDaemon (_getApp + _iconForNotificationData) and KDE's
    // Notification::setDesktopEntry:
    //   * the SENDER is identified by the desktop-entry hint and its icon comes
    //     from that desktop entry; the app-icon argument is only a fallback.
    //   * image/image-path is CONTENT, never the sender's identity.
    // Sandboxed apps (flatpaks) hand over a path inside their private /tmp, which
    // cannot be read from here, so every source is validated before it is painted:
    // Quickshell.iconPath(source, true) answers "" for a name the icon theme lacks
    // and for a path that cannot be loaded, instead of the magenta "missing
    // texture" placeholder. Without this, Vivaldi's dead scoped-tmp path is what
    // the card renders.
    function checkedIcon(source) {
        if (!source) return "";
        return Quickshell.iconPath(source, true) || "";
    }

    function entryIcon(entryId) {
        if (!entryId) return "";
        const entry = DesktopEntries.byId(entryId);
        return entry && entry.icon ? checkedIcon(entry.icon) : "";
    }

    readonly property string desktopEntryIcon: {
        if (!root.desktopEntry) return "";
        // Convention: a desktop id doubles as its themed icon name
        // (com.vivaldi.Vivaldi, md.obsidian.Obsidian, org.telegram.desktop).
        const asName = checkedIcon(root.desktopEntry);
        if (asName) return asName;
        const asEntry = entryIcon(root.desktopEntry);
        if (asEntry) return asEntry;
        return entryIcon(root.desktopEntry + ".desktop");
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
    readonly property string contentImage: checkedIcon(root.image)

    readonly property bool showContent: contentImage !== "" && !contentFailed
    readonly property bool showIdentityIcon: !showContent && identityIcon !== "" && !identityFailed
    readonly property bool showGlyph: !showContent && !showIdentityIcon

    Loader { // Placeholder glyph: nothing resolvable, or the resolved source failed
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
    Loader { // Sender identity icon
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
                if (status === Image.Error) {
                    root.identityFailed = true;
                }
            }
        }
    }
    Loader { // Content image, with the sender icon as a small badge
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
                    if (status === Image.Error) {
                        root.contentFailed = true;
                    }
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
                        if (status === Image.Error) {
                            root.identityFailed = true;
                        }
                    }
                }
            }
        }
    }
}
