import QtQuick

// Only edit the simple, single-line strings in examples/voxtype.toml.
// Keep comments, formatting and unrelated tables (including profiles) intact.
QtObject {
    function fields(text, changes) {
        let section = ""
        const values = {}
        const lines = text.split("\n")
        if (text.includes('"""') || text.includes("'''"))
            throw Error("The picker needs a config without multiline strings.")
        for (let i = 0; i < lines.length; ++i) {
            const line = lines[i]
            if (/^\s*\[/.test(line)) {
                const header = line.match(/^\s*\[\s*(\w+)\s*\]\s*(?:#.*)?$/)
                section = header ? header[1] : ""
                continue
            }
            if (section !== "whisper" && section !== "inference") continue
            const match = line.match(/^(\s*(\w+)\s*=\s*)(["'])([^"']*)\3(\s*(?:#.*)?)$/)
            if (!match) continue
            const key = section + "." + match[2]
            values[key] = match[4]
            if (changes && changes[key] !== undefined)
                lines[i] = match[1] + JSON.stringify(changes[key]) + match[5]
        }
        if (changes) {
            for (const key of Object.keys(changes))
                if (values[key] === undefined) throw Error("Add " + key + " as in examples/voxtype.toml.")
        }
        return { values: values, text: lines.join("\n") }
    }

    function selected(text, presets) {
        const v = fields(text, null).values
        return presets.findIndex(p => p.provider
            ? v["whisper.mode"] === "remote" && p.provider === v["whisper.remote_provider"]
                && p.model === v["whisper.remote_model"]
            : v["whisper.mode"] === "local" && p.model === v["whisper.model"]
                && p.device === v["inference.device"])
    }

    function prepare(text, preset) {
        const edits = preset.provider
            ? { "whisper.mode": "remote" }
            : { "whisper.mode": "local", "whisper.model": preset.model, "inference.device": preset.device }
        const next = fields(text, edits).text
        if (selected(next, [preset]) !== 0)
            throw Error("Set the Groq provider and model as in examples/voxtype.toml.")
        return next
    }
}
