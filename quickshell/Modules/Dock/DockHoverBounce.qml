import QtQuick
import qs.Common

QtObject {
    id: root

    property bool hovered: false
    property bool suppressed: false
    property bool barHosted: false
    // The dock's hoverBounce option; when off, icons stay put under the pointer.
    property bool allowed: true
    property int position: SettingsData.Position.Bottom
    property real distance: 40
    property real offset: 0
    readonly property bool enabled: allowed && !barHosted
    readonly property real direction: position === SettingsData.Position.Top || position === SettingsData.Position.Left ? 1 : -1

    // Switching the bounce off while an icon is raised puts it straight back.
    onEnabledChanged: {
        if (enabled)
            return;
        bounce.stop();
        exit.stop();
        offset = 0;
    }

    onHoveredChanged: {
        if (!enabled || suppressed)
            return;
        if (!hovered) {
            bounce.stop();
            exit.restart();
            return;
        }
        exit.stop();
        if (!bounce.running)
            bounce.restart();
    }

    readonly property NumberAnimation bounce: NumberAnimation {
        target: root
        property: "offset"
        to: root.direction * root.distance * 0.2
        duration: Theme.expressiveDurations.expressiveFastSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.expressiveCurves.expressiveFastSpatial
    }

    readonly property NumberAnimation exit: NumberAnimation {
        target: root
        property: "offset"
        to: 0
        duration: Theme.expressiveDurations.expressiveFastSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.expressiveCurves.expressiveFastSpatial
    }
}
