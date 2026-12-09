import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property string service: "steamos-screensaver-idle.service"
    readonly property string confDir: "\"$HOME/.config/steamos-screensaver\""
    readonly property string python: "\"$HOME/.local/share/steamos-screensaver/venv/bin/python\""
    property bool active: false
    property bool known: false
    property bool ready: false
    property string nowPlaying: ""
    property var history: []   // newest first: [{ time: Date, effect: string }]

    // Values that are written to the screensaver's config file when changed.
    readonly property int cfgTimeout: Plasmoid.configuration.idleTimeout
    readonly property string cfgExcluded: Plasmoid.configuration.excludedEffects
    readonly property bool cfgSkipVR: Plasmoid.configuration.skipSteamVR
    readonly property string cfgBanner: Plasmoid.configuration.bannerText
    readonly property string cfgFont: Plasmoid.configuration.bannerFont
    onCfgTimeoutChanged: if (ready) configTimer.restart()
    onCfgExcludedChanged: if (ready) configTimer.restart()
    onCfgSkipVRChanged: if (ready) configTimer.restart()
    onCfgBannerChanged: if (ready) bannerTimer.restart()
    onCfgFontChanged: if (ready) bannerTimer.restart()
    Component.onCompleted: ready = true

    Plasmoid.icon: "preferences-desktop-screensaver"
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    toolTipMainText: i18n("TTE Screensaver")
    toolTipSubText: !known ? "" : active
        ? i18n("On: starts after %1 of inactivity", formatDuration(cfgTimeout))
        : i18n("Off")

    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }
    function formatDuration(sec) {
        const m = Math.floor(sec / 60), s = sec % 60
        if (m === 0) return i18n("%1 s", s)
        return s === 0 ? i18n("%1 min", m) : i18n("%1 min %2 s", m, s)
    }

    function refresh() {
        exec.run("systemctl --user is-active " + service, (code, out) => {
            active = out.trim() === "active"
            known = true
        })
        exec.run("cat \"${XDG_RUNTIME_DIR:-/tmp}/steamos-screensaver/now-playing\" 2>/dev/null; echo ---; "
                 + "tail -n 30 \"$HOME/.local/state/steamos-screensaver/history\" 2>/dev/null", (code, out) => {
            const parts = out.split("---\n")
            nowPlaying = (parts[0] || "").trim()
            history = (parts[1] || "").split("\n")
                .map(line => line.trim().split(" "))
                .filter(f => f.length === 2 && /^[0-9]+$/.test(f[0]))
                .map(f => ({ time: new Date(parseInt(f[0]) * 1000), effect: f[1] }))
                .reverse()
        })
    }
    function formatTime(d) {
        const today = new Date().toDateString() === d.toDateString()
        const time = Qt.formatTime(d, Locale.ShortFormat)
        return today ? time : Qt.formatDate(d, "MMM d") + " " + time
    }
    function setEnabled(on) {
        exec.run("systemctl --user " + (on ? "enable --now " : "disable --now ") + service, refresh)
    }
    function preview(effect) {
        root.expanded = false
        const first = /^[a-z_]+$/.test(effect || "") ? " " + effect : ""
        // Give the popup time to close and the hand time to leave the mouse.
        exec.run("sleep 1.5; systemd-run --user --collect \"$HOME/.local/bin/steamos-screensaver\"" + first)
    }
    function writeConfig() {
        const excluded = ["dev_worm"].concat(cfgExcluded.split(" ").filter(e => /^[a-z_]+$/.test(e)))
        const content = "# Written by the TTE Screensaver widget: change these in its settings.\n"
            + "IDLE_TIMEOUT=" + Math.max(10, Math.round(cfgTimeout)) + "\n"
            + "EXCLUDE=\"" + excluded.join(" ") + "\"\n"
            + "SKIP_STEAMVR=" + (cfgSkipVR ? "true" : "false") + "\n"
        exec.run("mkdir -p " + confDir + " && printf '%s' " + shellQuote(content)
            + " > " + confDir + "/config && systemctl --user try-restart " + service)
    }
    function writeBanner() {
        const text = cfgBanner.trim() || "SteamOS"
        const font = /^[a-z0-9_]+$/.test(cfgFont) ? cfgFont : "ansi_shadow"
        exec.run(python + " -m pyfiglet -f " + font + " -w 1000 -- " + shellQuote(text)
            + " > " + confDir + "/screensaver.txt.new && mv " + confDir + "/screensaver.txt.new "
            + confDir + "/screensaver.txt")
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        property var callbacks: ({})
        onNewData: (source, data) => {
            const cb = callbacks[source]
            delete callbacks[source]
            disconnectSource(source)
            if (cb) cb(data["exit code"], data["stdout"], data["stderr"])
        }
        function run(cmd, cb) {
            if (cb) callbacks[cmd] = cb
            connectSource(cmd)
        }
    }

    Timer { id: configTimer; interval: 500; onTriggered: root.writeConfig() }
    Timer { id: bannerTimer; interval: 500; onTriggered: root.writeBanner() }
    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
    onExpandedChanged: if (root.expanded) refresh()

    fullRepresentation: Item {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 18
        Layout.preferredHeight: Kirigami.Units.gridUnit * 20

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                PlasmaComponents.Label {
                    text: i18n("Start when idle")
                    Layout.fillWidth: true
                }
                PlasmaComponents.Switch {
                    checked: root.active
                    onToggled: root.setEnabled(checked)
                }
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                font: Kirigami.Theme.smallFont
                text: !root.known ? i18n("Checking…") : root.active
                    ? i18n("Starts after %1 of inactivity.", root.formatDuration(root.cfgTimeout))
                    : i18n("Off. It won't start on its own.")
            }
            RowLayout {
                Layout.topMargin: Kirigami.Units.largeSpacing
                PlasmaComponents.Button {
                    icon.name: "media-playback-start"
                    text: i18n("Preview")
                    onClicked: root.preview("")
                }
                PlasmaComponents.Button {
                    icon.name: "configure"
                    text: i18n("Settings…")
                    onClicked: Plasmoid.internalAction("configure").trigger()
                }
            }

            Kirigami.Separator {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.largeSpacing
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                visible: root.nowPlaying !== ""
                text: i18n("Now playing: <b>%1</b>", root.nowPlaying)
                textFormat: Text.StyledText
            }
            RowLayout {
                Layout.fillWidth: true
                Kirigami.Heading {
                    level: 5
                    text: i18n("Recently played")
                    Layout.fillWidth: true
                }
                PlasmaComponents.Label {
                    visible: root.history.length > 0
                    text: i18n("Click to play")
                    font: Kirigami.Theme.smallFont
                    opacity: 0.6
                }
            }
            PlasmaComponents.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: historyList
                    clip: true
                    model: root.history

                    delegate: PlasmaComponents.ItemDelegate {
                        required property var modelData
                        width: ListView.view.width
                        onClicked: root.preview(modelData.effect)
                        contentItem: RowLayout {
                            PlasmaComponents.Label {
                                text: modelData.effect
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                            PlasmaComponents.Label {
                                text: root.formatTime(modelData.time)
                                opacity: 0.6
                            }
                        }
                    }

                    PlasmaExtras.PlaceholderMessage {
                        anchors.centerIn: parent
                        width: parent.width - Kirigami.Units.gridUnit * 2
                        visible: historyList.count === 0
                        iconName: "preferences-desktop-screensaver"
                        text: i18n("Nothing played yet")
                        explanation: i18n("Effects show up here after the screensaver runs.")
                    }
                }
            }
        }
    }
}
