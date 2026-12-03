import QtQuick
import qs.Common
import qs.DCommon.Widgets

// HDR, exposure and its metering, exposure time and gain, focus mode and position, every control
// on a path of the selected camera's description
SectionCard {
    id: section

    property var ctl

    title: "Picture"
    // the camera takes these while asleep too and keeps them when it wakes
    enabled: ctl.available || arranging
    opacity: ctl.available || arranging ? 1 : 0.38

    SettingToggle {
        width: parent.width
        link: section.ctl.link
        path: "exposure.hdr"
        text: "HDR"
    }

    SettingChips {
        width: parent.width
        link: section.ctl.link
        path: "exposure.mode"
        text: "Exposure"
        labels: section.ctl.labels("exposure.mode")
    }

    SettingChips {
        width: parent.width
        link: section.ctl.link
        path: "exposure.region"
        text: "Metering"
        labels: section.ctl.labels("exposure.region")
    }

    // Blocked, with the reason, until exposure.mode is manual (the description's `requires`)
    SettingSlider {
        width: parent.width
        link: section.ctl.link
        path: "exposure.time"
        text: "Exposure time"
    }

    // Blocked, with the reason, until exposure.mode is manual (the description's `requires`, as for the time)
    SettingSlider {
        width: parent.width
        link: section.ctl.link
        path: "exposure.gain"
        text: "Gain"
    }

    // Focus follows the description: shown only for a camera whose focus has an effect
    // (`no_effect` false); the position is blocked, with the reason, until the focus is manual
    SettingChips {
        width: parent.width
        link: section.ctl.link
        path: "focus.mode"
        text: "Focus"
        labels: section.ctl.labels("focus.mode")
        visible: link.has(path) && link.setting(path)?.no_effect !== true
    }

    SettingSlider {
        width: parent.width
        link: section.ctl.link
        path: "focus.position"
        text: "Focus position"
        hideNoEffect: true
    }
}
