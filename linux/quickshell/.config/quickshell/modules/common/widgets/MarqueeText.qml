import qs.modules.common
import qs.modules.common.widgets
import QtQuick

/**
 * Single line of text that scrolls horizontally when it does not fit its width.
 */
Item {
    id: root

    property string text
    property alias font: label.font
    property alias color: label.color
    property real speed: 40 // px per second
    property int holdDuration: 1500 // pause before each pass, ms

    readonly property bool scrolling: width > 0 && label.implicitWidth > width
    readonly property int scrollDuration: Math.max(1, Math.round(label.implicitWidth / root.speed * 1000))

    clip: true
    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    StyledText {
        id: label
        text: root.text
        x: 0
        wrapMode: Text.NoWrap
        maximumLineCount: 1
    }

    SequentialAnimation {
        id: marquee
        loops: Animation.Infinite
        PauseAnimation { duration: root.holdDuration }
        NumberAnimation {
            target: label
            property: "x"
            from: 0
            to: -label.implicitWidth
            duration: root.scrollDuration
        }
        PropertyAction { target: label; property: "x"; value: 0 }
    }

    function restart(): void {
        marquee.stop();
        label.x = 0;
        marquee.running = root.scrolling && root.visible && root.enabled;
    }

    onTextChanged: restart()
    onWidthChanged: restart()
    onScrollingChanged: restart()
    onVisibleChanged: restart()
    Component.onCompleted: restart()
}
