import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    readonly property string configDir: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    readonly property string config: configDir + "/voxtype/config.toml"
    readonly property string requested: Quickshell.env("PULSE_PRESET") || ""
    property string original
    property string candidate
    property string temporary
    property string target
    property var preset
    property bool headless: requested !== ""

    Presets { id: presets }
    Selection { id: selection }
    FileView {
        id: source
        path: root.config
        blockAllReads: true
        printErrors: false
    }
    FileView {
        id: stage
        blockWrites: true
        atomicWrites: false // Only ever write to the private mktemp file.
        printErrors: false
        onSaveFailed: root.fail("Could not write the temporary configuration.")
        onSaved: Qt.callLater(root.validate)
    }

    PanelWindow {
        id: window
        visible: !root.headless
        color: "transparent"
        implicitWidth: picker.implicitWidth
        implicitHeight: picker.implicitHeight
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "voxtype-pulse"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        ModelPicker {
            id: picker
            anchors.fill: parent
            presets: presets.items
            onDismissed: Qt.quit()
            onChosen: index => root.choose(index)
        }
    }

    // Each command gets its own argv. Neither config values nor key material
    // are interpolated into a shell command.
    Process {
        id: job
        property var callback
        property string failure
        stdout: StdioCollector { id: output }
        stderr: StdioCollector {}
        onExited: (code, status) => {
            const result = output.text.trim()
            const done = callback
            const error = failure
            Qt.callLater(() => {
                if (code !== 0 || status !== 0) root.fail(error)
                else done(result)
            })
        }
    }
    function run(argv, error, done) {
        job.command = argv
        job.failure = error
        job.callback = done
        job.running = true
    }
    function fail(message) {
        if (temporary) {
            Quickshell.execDetached(["rm", "-f", "--", temporary])
            temporary = ""
        }
        picker.message = message
        picker.failed = true
        picker.busy = false
        if (headless) {
            console.error(message)
            Qt.exit(1)
        }
    }
    function choose(index) {
        if (picker.busy) return
        if (index < 0) return fail("Unknown preset.")
        picker.selected = index
        picker.busy = true
        picker.failed = false
        picker.message = "Checking " + presets.items[index].title + "…"
        preset = presets.items[index]
        try {
            source.reload()
            original = source.text()
            candidate = selection.prepare(original, preset)
        } catch (error) {
            return fail(error.message)
        }
        if (preset.provider) {
            run(["voxtype", "keys", "check", preset.provider],
                "Set a key first with voxtype keys set " + preset.provider + ".", stageConfig)
        } else stageConfig()
    }
    function stageConfig() {
        // Resolve dotfile symlinks and stage on the same filesystem as the target.
        run(["realpath", "-e", "--", config], "Cannot locate config.toml.", path => {
            target = path
            run(["mktemp", "--", path + ".pulse.XXXXXXXX"], "Cannot stage the config.", file => {
                temporary = file
                stage.path = file
                stage.setText(candidate)
            })
        })
    }
    function validate() {
        run(["voxtype", "-c", temporary, "config", "validate-selection"],
            "Check the model installation with voxtype setup model --list.", () => {
            run(["voxtype", "-c", temporary, "config", "get", "--json"],
                "Cannot read the proposed settings.", verify)
        })
    }
    function verify(data) {
        let settings
        try { settings = JSON.parse(data) }
        catch (error) { return fail("Cannot read Voxtype settings.") }
        const matches = preset.provider
            ? settings["dictation.source"] === "cloud" && settings["dictation.cloud_engine"] === "remote"
                && !settings["whisper.remote_endpoint"] && !settings["whisper.remote_path"]
                && settings["whisper.remote_provider"] === preset.provider
                && settings["whisper.remote_model"] === preset.model
            : settings["dictation.source"] === "local" && settings["dictation.local_engine"] === "whisper"
                && settings["whisper.model"] === preset.model
        if (!matches) return fail("Check for conflicting engine, source or endpoint settings.")
        run(["voxtype", "status"], "Cannot check Voxtype status.", state => {
            if (state !== "idle" && state !== "stopped")
                return fail("Finish dictating before switching models.")
            source.reload()
            if (source.text() !== original) return fail("Config changed. Please select again.")
            picker.message = "Applying " + preset.title + "…"
            run(["mv", "-fT", "--", temporary, target], "Cannot update the configuration.", () => {
                temporary = ""
                picker.current = picker.selected
                run(["systemctl", "--user", "restart", "voxtype.service"],
                    "Settings saved. Could not restart voxtype.service.", () => Qt.quit())
            })
        })
    }
    Component.onCompleted: {
        try { picker.current = selection.selected(source.text(), presets.items) }
        catch (error) { return fail(error.message) }
        if (headless) choose(presets.items.findIndex(p => p.id === requested))
    }
}
