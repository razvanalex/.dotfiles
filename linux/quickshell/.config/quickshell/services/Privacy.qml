pragma Singleton
pragma ComponentBehavior: Bound
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

/**
 * Screensharing and mic activity.
 *
 * Both come from PipeWire's link graph, which is the OS-level fact: an
 * application capturing audio shows up as an audio source feeding an input
 * stream (its own capture node). That makes the answer device-agnostic — the
 * built-in mic, a USB mic or the AirPods all look the same here — and
 * independent of any one daemon's policy state.
 */
Singleton {
    id: root

    readonly property var screenGroups: Pipewire.linkGroups.values.filter(pwlg => pwlg.source?.type === PwNodeType.VideoSource)
    readonly property var micGroups: Pipewire.linkGroups.values.filter(pwlg => pwlg.source?.type === PwNodeType.AudioSource && pwlg.target?.type === PwNodeType.AudioInStream)

    // An array is not a bool: compare lengths so these stay real booleans.
    readonly property bool screenSharing: screenGroups.length > 0
    readonly property bool micActive: micGroups.length > 0

    /// Names of the applications holding the microphone, best effort: the
    /// stream node is the application's own capture node, so its properties
    /// usually carry the name it registered with.
    readonly property var micApps: {
        const names = [];
        for (const group of micGroups) {
            try {
                const props = group.target?.properties ?? {};
                const name = props["application.name"] ?? props["application.process.binary"] ?? "";
                if (name !== "")
                    names.push(name);
            } catch (e) {
                // a stream that vanished mid-iteration: nothing to name
            }
        }
        return names;
    }
}
