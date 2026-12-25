import QtQuick
import QtTest
import "../picker"

TestCase {
    name: "Selection"
    when: windowShown
    Presets { id: presets }
    Selection { id: selection }

    readonly property string local:
        "[whisper]\nmode = \"local\"\nmodel = \"small\" # keep\n" +
        "remote_provider = \"groq\"\nremote_model = \"whisper-large-v3-turbo\"\n" +
        "[inference]\ndevice = 'vulkan:0'\n" +
        "[profiles.code]\nmodel = \"tiny\"\n[osd]\nstyle = \"pulse\"\n"

    function test_presets() {
        let text = local
        for (const i of [2, 1, 3, 0]) {
            text = selection.prepare(text, presets.items[i])
            compare(selection.selected(text, presets.items), i)
            verify(text.includes(" # keep"))
            verify(text.endsWith("[profiles.code]\nmodel = \"tiny\"\n[osd]\nstyle = \"pulse\"\n"))
        }
    }
    function test_remoteOnlyChangesMode() {
        compare(selection.prepare(local, presets.items[3]), local.replace('"local"', '"remote"'))
    }
    function test_refusesIncompleteConfig() {
        for (const bad of [local.replace("[inference]", "[audio]"), "", local + 'x = """\n"""']) {
            let failed = false
            try { selection.prepare(bad, presets.items[2]) }
            catch (error) { failed = true }
            verify(failed)
        }
    }
    function test_refusesOtherProvider() {
        let failed = false
        try { selection.prepare(local.replace("groq", "other"), presets.items[3]) }
        catch (error) { failed = true }
        verify(failed)
    }

    ModelPicker {
        id: picker
        presets: presets.items
        current: 0
    }
    SignalSpy { id: chosen; target: picker; signalName: "chosen" }
    SignalSpy { id: dismissed; target: picker; signalName: "dismissed" }
    function test_navigation() {
        picker.forceActiveFocus()
        keyClick(Qt.Key_Up)
        compare(picker.selected, 3)
        keyClick(Qt.Key_Down)
        compare(picker.selected, 0)
        keyClick(Qt.Key_Return)
        compare(chosen.signalArguments[0][0], 0)
        keyClick(Qt.Key_Escape)
        compare(dismissed.count, 1)
        picker.busy = true
        keyClick(Qt.Key_Down)
        keyClick(Qt.Key_Return)
        compare(picker.selected, 0)
        compare(chosen.count, 1)
    }
}
