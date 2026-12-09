import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    property alias cfg_idleTimeout: timeoutSpin.value
    property alias cfg_bannerText: bannerField.text
    property alias cfg_skipSteamVR: vrCheck.checked
    property string cfg_bannerFont
    property string cfg_excludedEffects

    property int cfg_idleTimeoutDefault
    property string cfg_bannerTextDefault
    property string cfg_bannerFontDefault
    property bool cfg_skipSteamVRDefault
    property string cfg_excludedEffectsDefault

    readonly property var effects: ["beams", "binarypath", "blackhole", "bouncyballs", "bubbles",
        "burn", "colorshift", "crumble", "decrypt", "errorcorrect", "expand", "fireworks",
        "highlight", "laseretch", "matrix", "middleout", "orbittingvolley", "overflow", "pour",
        "print", "rain", "randomsequence", "rings", "scattered", "slice", "slide", "smoke",
        "spotlights", "spray", "swarm", "sweep", "synthgrid", "thunderstorm", "unstable",
        "vhstape", "waves", "wipe"]
    readonly property var fonts: [
        { value: "ansi_shadow", text: "ANSI Shadow" },
        { value: "ansi_regular", text: "ANSI Regular" },
        { value: "big", text: "Big" },
        { value: "doom", text: "Doom" },
        { value: "slant", text: "Slant" },
        { value: "standard", text: "Standard" },
        { value: "small", text: "Small" },
        { value: "bloody", text: "Bloody" },
        { value: "delta_corps_priest_1", text: "Delta Corps Priest" },
        { value: "electronic", text: "Electronic" }
    ]

    function excludedList() {
        return cfg_excludedEffects.split(" ").filter(e => e.length > 0)
    }
    function setEffect(name, on) {
        let list = excludedList().filter(e => e !== name)
        if (!on) list.push(name)
        cfg_excludedEffects = list.join(" ")
    }
    function formatDuration(sec) {
        const m = Math.floor(sec / 60), s = sec % 60
        if (m === 0) return i18n("%1 s", s)
        return s === 0 ? i18n("%1 min", m) : i18n("%1 min %2 s", m, s)
    }

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18n("Start after:")
            QQC2.SpinBox {
                id: timeoutSpin
                from: 10
                to: 7200
                stepSize: 30
                editable: true
                textFromValue: (value) => i18n("%1 s", value)
                valueFromText: (text) => parseInt(text) || 150
            }
            QQC2.Label {
                text: i18n("of inactivity (%1)", page.formatDuration(timeoutSpin.value))
            }
        }

        QQC2.CheckBox {
            id: vrCheck
            Kirigami.FormData.label: i18n("SteamVR:")
            text: i18n("Don't start while SteamVR is running")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.TextField {
            id: bannerField
            Kirigami.FormData.label: i18n("Banner text:")
            placeholderText: "SteamOS"
            maximumLength: 40
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("Banner font:")
            model: page.fonts
            textRole: "text"
            valueRole: "value"
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(page.cfg_bannerFont))
            onActivated: page.cfg_bannerFont = currentValue
        }
        QQC2.Label {
            text: i18n("Keep the text short: big fonts need a lot of screen width.")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }

        Item { Kirigami.FormData.isSection: true }

        RowLayout {
            Kirigami.FormData.label: i18n("Effects:")
            QQC2.Button {
                text: i18n("Select all")
                icon.name: "edit-select-all"
                onClicked: page.cfg_excludedEffects = ""
            }
            QQC2.Label {
                text: i18n("One is picked at random each time.")
                opacity: 0.7
            }
        }
        GridLayout {
            columns: 3
            columnSpacing: Kirigami.Units.largeSpacing
            Repeater {
                model: page.effects
                QQC2.CheckBox {
                    required property string modelData
                    readonly property bool included: !page.excludedList().includes(modelData)
                    text: modelData
                    checked: included
                    // Keep at least one effect selected.
                    enabled: !included || page.excludedList().length < page.effects.length - 1
                    onToggled: page.setEffect(modelData, checked)
                }
            }
        }
    }
}
