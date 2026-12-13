pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.modules.common
import qs.modules.common.widgets
import qs.services

PanelWindow {
    id: root
    signal chosen(string target, bool sound)
    signal dismiss()

    anchors.top: true
    margins.top: Appearance.sizes.barHeight
    exclusiveZone: 0
    color: "transparent"
    implicitWidth: Math.min(400, screen ? screen.width - 24 : 400)
    implicitHeight: options.implicitHeight + 32
    WlrLayershell.namespace: "quickshell:captureMenu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    component CaptureButton: DialogButton {
        Accessible.name: buttonText
        Layout.fillWidth: true
        colBackground: activeFocus ? Appearance.colors.colLayer3 : Appearance.colors.colLayer2
    }

    Rectangle {
        anchors.fill: parent
        radius: Appearance.rounding.large
        color: Appearance.colors.colLayer0

        ColumnLayout {
            id: options
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8

            Keys.onEscapePressed: root.dismiss()
            Component.onCompleted: screenshotButton.forceActiveFocus()

            StyledText {
                text: Translation.tr("Capture")
                font.pixelSize: Appearance.font.pixelSize.larger
            }

            CaptureButton {
                id: screenshotButton
                buttonText: Translation.tr("Screenshot a region")
                onClicked: root.chosen("screenshot", false)
            }

            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Include desktop audio")
                }
                StyledSwitch {
                    id: desktopAudio
                    Accessible.name: Translation.tr("Include desktop audio")
                }
            }

            CaptureButton {
                buttonText: Translation.tr("Record a region")
                onClicked: root.chosen("region", desktopAudio.checked)
            }
            CaptureButton {
                buttonText: Translation.tr("Record the focused screen")
                onClicked: root.chosen("screen", desktopAudio.checked)
            }
            CaptureButton {
                buttonText: Translation.tr("Record a window or workspace")
                onClicked: root.chosen("portal", desktopAudio.checked)
            }
            CaptureButton {
                buttonText: Translation.tr("Record a browser tab")
                onClicked: root.chosen("tab", false)
            }
        }
    }
}
