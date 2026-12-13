import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property string protectionMessage: ""
    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)

    property string currentIndicator: "volume"
    property string lockKey: ""
    property bool lockEnabled: false
    property var indicators: [
        {
            id: "volume",
            sourceUrl: "indicators/VolumeIndicator.qml"
        },
        {
            id: "brightness",
            sourceUrl: "indicators/BrightnessIndicator.qml"
        },
        {
            id: "gamma",
            sourceUrl: "indicators/GammaIndicator.qml"
        },
    ]

    function triggerOsd() {
        GlobalStates.osdVolumeOpen = true;
        osdTimeout.restart();
    }

    Timer {
        id: osdTimeout
        interval: Config.options.osd.timeout
        repeat: false
        running: false
        onTriggered: {
            GlobalStates.osdVolumeOpen = false;
            root.protectionMessage = "";
        }
    }

    Connections {
        target: Brightness
        function onBrightnessChanged() {
            root.protectionMessage = "";
            root.currentIndicator = "brightness";
            root.triggerOsd();
        }
    }

    Connections {
        target: Hyprsunset
        function onGammaChangeAttempt() {
            root.protectionMessage = "";
            root.currentIndicator = "gamma";
            root.triggerOsd();
        }
    }

    Connections {
        // Listen to volume changes
        target: Audio.sink?.audio ?? null
        function onVolumeChanged() {
            if (!Audio.ready)
                return;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
        function onMutedChanged() {
            if (!Audio.ready)
                return;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
    }

    Connections {
        // Listen to protection triggers
        target: Audio
        function onSinkProtectionTriggered(reason) {
            root.protectionMessage = reason;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
    }

    component LockKeyReader: Process {
        id: reader
        required property string key
        required property string hyprlandField
        command: ["sh", "-c",
            "for led in /sys/class/leds/*::\"$1\"/brightness; do [ -r \"$led\" ] && exec cat \"$led\"; done; hyprctl devices -j | jq -r --arg field \"$2\" '.keyboards[] | select(.main) | .[$field]'",
            "lock-key", key, hyprlandField]

        function readAfterRelease() {
            ledDelay.restart();
        }

        readonly property Timer ledDelay: Timer {
            interval: 50
            onTriggered: {
                if (reader.running)
                    restart();
                else
                    reader.running = true;
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                const state = text.trim();
                if (!["0", "1", "true", "false"].includes(state))
                    return;
                root.lockKey = reader.key;
                root.lockEnabled = state === "1" || state === "true";
                root.protectionMessage = "";
                root.currentIndicator = "lock";
                root.triggerOsd();
            }
        }
    }

    LockKeyReader {
        id: capsLockReader
        key: "capslock"
        hyprlandField: "capsLock"
    }

    LockKeyReader {
        id: numLockReader
        key: "numlock"
        hyprlandField: "numLock"
    }

    Loader {
        id: osdLoader
        active: GlobalStates.osdVolumeOpen

        sourceComponent: PanelWindow {
            id: osdRoot
            color: "transparent"

            screen: root.focusedScreen ?? null

            WlrLayershell.namespace: "quickshell:onScreenDisplay"
            WlrLayershell.layer: WlrLayer.Overlay
            anchors {
                top: !Config.options.bar.bottom
                bottom: Config.options.bar.bottom
            }
            mask: Region {
                item: osdValuesWrapper
            }

            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            margins {
                top: Appearance.sizes.barHeight
                bottom: Appearance.sizes.barHeight
            }

            implicitWidth: columnLayout.implicitWidth
            implicitHeight: columnLayout.implicitHeight
            visible: osdLoader.active

            ColumnLayout {
                id: columnLayout
                anchors.horizontalCenter: parent.horizontalCenter

                Item {
                    id: osdValuesWrapper
                    // Extra space for shadow
                    implicitHeight: contentColumnLayout.implicitHeight
                    implicitWidth: contentColumnLayout.implicitWidth
                    clip: true

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: GlobalStates.osdVolumeOpen = false
                    }

                    Column {
                        id: contentColumnLayout
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                        }
                        spacing: 0

                        Loader {
                            source: root.indicators.find(i => i.id === root.currentIndicator)?.sourceUrl ?? ""
                        }

                        Loader {
                            active: root.currentIndicator === "lock"
                            sourceComponent: Item {
                                implicitWidth: lockPill.implicitWidth + 2 * Appearance.sizes.elevationMargin
                                implicitHeight: lockPill.implicitHeight + 2 * Appearance.sizes.elevationMargin

                                StyledRectangularShadow {
                                    target: lockPill
                                }

                                Rectangle {
                                    id: lockPill
                                    anchors.centerIn: parent
                                    width: implicitWidth
                                    height: implicitHeight
                                    implicitWidth: lockRow.implicitWidth + 32
                                    implicitHeight: lockRow.implicitHeight + 18
                                    color: Appearance.colors.colLayer0
                                    radius: Appearance.rounding.full

                                    RowLayout {
                                        id: lockRow
                                        anchors.centerIn: parent
                                        spacing: 10

                                        MaterialSymbol {
                                            text: root.lockKey === "capslock" ? "keyboard_capslock" : "dialpad"
                                            iconSize: 24
                                            color: Appearance.colors.colOnLayer0
                                        }

                                        StyledText {
                                            readonly property string keyName: root.lockKey === "capslock" ? Translation.tr("Caps Lock") : Translation.tr("Num Lock")
                                            text: (root.lockEnabled ? Translation.tr("%1 on") : Translation.tr("%1 off")).arg(keyName)
                                            color: Appearance.colors.colOnLayer0
                                        }
                                    }
                                }
                            }
                        }

                        Item {
                            id: protectionMessageWrapper
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitHeight: protectionMessageBackground.implicitHeight
                            implicitWidth: protectionMessageBackground.implicitWidth
                            opacity: root.protectionMessage !== "" ? 1 : 0

                            StyledRectangularShadow {
                                target: protectionMessageBackground
                            }
                            Rectangle {
                                id: protectionMessageBackground
                                anchors.centerIn: parent
                                color: Appearance.m3colors.m3error
                                property real padding: 10
                                implicitHeight: protectionMessageRowLayout.implicitHeight + padding * 2
                                implicitWidth: protectionMessageRowLayout.implicitWidth + padding * 2
                                radius: Appearance.rounding.normal

                                RowLayout {
                                    id: protectionMessageRowLayout
                                    anchors.centerIn: parent
                                    MaterialSymbol {
                                        id: protectionMessageIcon
                                        text: "dangerous"
                                        iconSize: Appearance.font.pixelSize.hugeass
                                        color: Appearance.m3colors.m3onError
                                    }
                                    StyledText {
                                        id: protectionMessageTextWidget
                                        horizontalAlignment: Text.AlignHCenter
                                        color: Appearance.m3colors.m3onError
                                        wrapMode: Text.Wrap
                                        text: root.protectionMessage
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "osdVolume"

        function lockKey(key: string): void {
            if (key === "capslock")
                capsLockReader.readAfterRelease();
            else if (key === "numlock")
                numLockReader.readAfterRelease();
        }

        function trigger() {
            root.triggerOsd();
        }

        function hide() {
            GlobalStates.osdVolumeOpen = false;
        }

        function toggle() {
            GlobalStates.osdVolumeOpen = !GlobalStates.osdVolumeOpen;
        }
    }
    GlobalShortcut {
        name: "osdVolumeTrigger"
        description: "Triggers volume OSD on press"

        onPressed: {
            root.triggerOsd();
        }
    }
    GlobalShortcut {
        name: "osdVolumeHide"
        description: "Hides volume OSD on press"

        onPressed: {
            GlobalStates.osdVolumeOpen = false;
        }
    }
}
