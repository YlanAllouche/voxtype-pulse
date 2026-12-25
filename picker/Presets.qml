import QtQuick

QtObject {
    readonly property var items: [
        { id: "gpu", title: "Whisper Small", detail: "Local · Vulkan", tag: "GPU", model: "small", device: "vulkan:0" },
        { id: "base", title: "Whisper Base.en", detail: "Local · Vulkan", tag: "GPU", model: "base.en", device: "vulkan:0" },
        { id: "cpu", title: "Whisper Base.en", detail: "Local · CPU", tag: "CPU", model: "base.en", device: "cpu" },
        { id: "groq", title: "Whisper Large V3 Turbo", detail: "Audio sent to Groq", tag: "CLOUD", model: "whisper-large-v3-turbo", provider: "groq" }
    ]
}
