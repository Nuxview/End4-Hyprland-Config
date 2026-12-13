pragma ComponentBehavior: Bound
import qs
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Scope {
    id: root

    property bool captureMenuOpen: false
    property string captureTarget: ""
    property bool captureSound: false

    function showCapture() {
        if (root.captureMenuOpen) {
            root.captureMenuOpen = false;
            return;
        }
        recorderStatus.running = true;
    }

    Process {
        id: recorderStatus
        command: [Directories.recordScriptPath, "--status"]
        onExited: exitCode => {
            root.dismiss();
            if (exitCode === 0)
                Quickshell.execDetached([Directories.recordScriptPath, "--stop"]);
            else
                root.captureMenuOpen = true;
        }
    }

    Loader {
        active: root.captureMenuOpen
        sourceComponent: CaptureMenu {
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
            onDismiss: root.captureMenuOpen = false
            onChosen: (target, sound) => {
                root.captureTarget = target;
                root.captureSound = sound;
                root.captureMenuOpen = false;
                startCapture.restart();
            }
        }
    }

    Timer {
        id: startCapture
        interval: 150
        onTriggered: {
            switch (root.captureTarget) {
            case "screenshot":
                root.screenshot();
                break;
            case "region":
                if (root.captureSound)
                    root.recordWithSound();
                else
                    root.record();
                break;
            case "screen":
            case "portal":
                const option = root.captureTarget === "screen" ? "--fullscreen" : "--portal";
                Quickshell.execDetached([Directories.recordScriptPath, option, ...(root.captureSound ? ["--sound"] : [])]);
                break;
            case "tab":
                Quickshell.execDetached(["xdg-open", Quickshell.shellPath("scripts/videos/tab-recorder.html")]);
                break;
            }
        }
    }

    function dismiss() {
        GlobalStates.regionSelectorOpen = false
    }

    property var action: RegionSelection.SnipAction.Copy
    property var selectionMode: RegionSelection.SelectionMode.RectCorners
    
    Variants {
        model: Quickshell.screens
        delegate: Loader {
            id: regionSelectorLoader
            required property var modelData
            active: GlobalStates.regionSelectorOpen

            sourceComponent: RegionSelection {
                screen: regionSelectorLoader.modelData
                onDismiss: root.dismiss()
                action: root.action
                selectionMode: root.selectionMode
            }
        }
    }

    function screenshot() {
        root.action = RegionSelection.SnipAction.Copy
        root.selectionMode = RegionSelection.SelectionMode.RectCorners
        GlobalStates.regionSelectorOpen = true
    }

    function search() {
        root.action = RegionSelection.SnipAction.Search
        if (Config.options.search.imageSearch.useCircleSelection) {
            root.selectionMode = RegionSelection.SelectionMode.Circle
        } else {
            root.selectionMode = RegionSelection.SelectionMode.RectCorners
        }
        GlobalStates.regionSelectorOpen = true
    }

    function ocr() {
        root.action = RegionSelection.SnipAction.CharRecognition
        root.selectionMode = RegionSelection.SelectionMode.RectCorners
        GlobalStates.regionSelectorOpen = true
    }

    function record() {
        root.action = RegionSelection.SnipAction.Record
        root.selectionMode = RegionSelection.SelectionMode.RectCorners
        // If already open then re-trigger to stop recording
        if (GlobalStates.regionSelectorOpen) GlobalStates.regionSelectorOpen = false
        GlobalStates.regionSelectorOpen = true
    }

    function recordWithSound() {
        root.action = RegionSelection.SnipAction.RecordWithSound
        root.selectionMode = RegionSelection.SelectionMode.RectCorners
        // If already open then re-trigger to stop recording
        if (GlobalStates.regionSelectorOpen) GlobalStates.regionSelectorOpen = false
        GlobalStates.regionSelectorOpen = true
    }

    IpcHandler {
        target: "region"

        function capture() {
            root.showCapture()
        }

        function screenshot() {
            root.screenshot()
        }
        function search() {
            root.search()
        }
        function ocr() {
            root.ocr()
        }
        function record() {
            root.record()
        }
        function recordWithSound() {
            root.recordWithSound()
        }
    }

    GlobalShortcut {
        name: "captureMenu"
        description: "Open capture options or stop recording"
        onPressed: root.showCapture()
    }
    GlobalShortcut {
        name: "regionScreenshot"
        description: "Takes a screenshot of the selected region"
        onPressed: root.screenshot()
    }
    GlobalShortcut {
        name: "regionSearch"
        description: "Searches the selected region"
        onPressed: root.search()
    }
    GlobalShortcut {
        name: "regionOcr"
        description: "Recognizes text in the selected region"
        onPressed: root.ocr()
    }
    GlobalShortcut {
        name: "regionRecord"
        description: "Records the selected region"
        onPressed: root.record()
    }
    GlobalShortcut {
        name: "regionRecordWithSound"
        description: "Records the selected region with sound"
        onPressed: root.recordWithSound()
    }
}
