pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

/**
 * macOS-style privacy tell: a red dot while an application captures the
 * microphone, a blue one while a screen is shared.
 *
 * The state comes from PipeWire's link graph (qs.services.Privacy), so this
 * covers every capture device and does not depend on any single daemon being
 * up. It is deliberately not the AirPods uplink state: that one says what the
 * pods are doing, this one says what applications are doing.
 */
MouseArea {
    id: root

    readonly property bool mic: Privacy.micActive
    readonly property bool screen: Privacy.screenSharing

    implicitWidth: row.implicitWidth + 10
    implicitHeight: Appearance.sizes.barHeight
    visible: mic || screen
    enabled: visible
    hoverEnabled: true
    acceptedButtons: Qt.NoButton

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Rectangle {
            visible: root.mic
            implicitWidth: 7
            implicitHeight: 7
            radius: 3.5
            color: Appearance.m3colors.m3error
        }
        Rectangle {
            visible: root.screen
            implicitWidth: 7
            implicitHeight: 7
            radius: 3.5
            color: Appearance.colors.colPrimary
        }
    }

    PopupToolTip {
        text: root.mic ? (root.screen ? Translation.tr("Microphone and screen in use") : (Privacy.micApps.length > 0 ? Translation.tr("Microphone: ") + Privacy.micApps.join(", ") : Translation.tr("Microphone in use"))) : Translation.tr("Screen sharing")
        extraVisibleCondition: root.containsMouse
        anchorEdges: !Config.options.bar.bottom ? Edges.Bottom : Edges.Top
    }
}
