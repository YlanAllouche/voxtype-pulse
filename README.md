# Pulse for Voxtype

A small QML on-screen display and model picker for Wayland. [Voxtype](https://github.com/peteonrails/voxtype) records, transcribes and pastes. [Quickshell](https://quickshell.org/) draws the overlay and lets you switch models between takes.

<p align="center">
  <img src="docs/images/recording.png" width="660" alt="Recording with a coral microphone, a live waveform and a timer">
</p>

Try the same phrase with Whisper Small and Base.en on a GPU. Switch Base.en to CPU to compare latency on the same model, or try Large V3 Turbo through Groq. The dictation shortcut and paste behavior stay the same.

<p align="center">
  <img src="docs/images/picker.png" width="476" alt="Model picker with two Vulkan presets, a CPU preset and a Groq cloud preset">
</p>

The green dot marks the configured preset. Click a row or use **↑ ↓** and **Enter**. **Esc** closes the picker. It starts on demand and exits after selection. Both interfaces are QML, with no external menu launcher.

## What the overlay shows

The waveform follows microphone peaks. In the last ten seconds of a timed recording, the clock turns amber and counts down. During transcription, the animation changes and the model name appears. A short confirmation shows how much text was produced.

<p align="center">
  <img src="docs/images/countdown.png" width="620" alt="Recording with eight seconds left"><br>
  <img src="docs/images/transcribing.png" width="620" alt="Transcribing with the small model"><br>
  <img src="docs/images/ok.png" width="410" alt="Done, 82 characters">
</p>

<details>
<summary>Microphone, transcription and paste errors</summary>

<p align="center">
  <img src="docs/images/no_input.png" width="390" alt="Microphone silent">
  <img src="docs/images/no_speech.png" width="390" alt="No speech detected">
  <img src="docs/images/error.png" width="390" alt="Transcription failed">
  <img src="docs/images/output_failed.png" width="390" alt="Couldn’t paste text">
</p>
</details>

## Install

Use a Wayland compositor with layer-shell support. The QML has no compositor-specific imports. The example bindings use Hyprland.

Tested with Voxtype 1.4.0 and Quickshell 0.3.1. Start with working Voxtype dictation, including the Quickshell frontend and audio bridge. The optional picker expects a systemd user service named `voxtype.service`, GNU coreutils and `voxtype` on the session PATH.

### 1. Install the overlay

```sh
git clone https://github.com/YlanAllouche/voxtype-pulse.git
cd voxtype-pulse
config="${XDG_CONFIG_HOME:-$HOME/.config}"
mkdir -p "$config/voxtype/osd/pulse"
cp pulse/* "$config/voxtype/osd/pulse/"
```

If the Voxtype Quickshell frontend isn't installed yet, run `voxtype setup quickshell` with a Voxtype package that includes the frontend files. Merge these values into the existing `[osd]` section of `$config/voxtype/config.toml`.

```toml
[osd]
enabled = true
frontend = "quickshell"
style = "pulse"
```

Restart Voxtype while idle. The preview uses a simulated waveform without opening the microphone.

```sh
systemctl --user restart voxtype.service
voxtype osd preview --duration 5
```

You can stop here and use the display with your existing Voxtype engine.

### 2. Add the model picker

```sh
mkdir -p "$config/quickshell/voxtype-pulse"
cp picker/*.qml "$config/quickshell/voxtype-pulse/"
```

Merge the `[whisper]` and `[inference]` settings from [examples/voxtype.toml](examples/voxtype.toml) into your config. Keep the single-line string assignments shown there. For a CPU-only setup, set `device = "cpu"` and `model = "base.en"`. The GPU presets require a Vulkan-capable build and use device 0.

Download any missing local models, then validate your selection and open the picker.

```sh
voxtype setup --download --model small
voxtype setup --download --model base.en
voxtype config validate-selection
systemctl --user restart voxtype.service
qs -n -c voxtype-pulse
```

**Groq is optional.** Run `voxtype keys set groq` to store a key through Voxtype. Selecting the cloud row sends subsequent dictation audio to Groq until you switch back to a local preset. The picker checks for a key before switching. It never asks for a key itself.

The picker stages a copy of the config, validates it with Voxtype, checks for active dictation, then replaces the config and restarts the service. It follows config symlinks and edits the target. Changes persist across sessions. If the service fails to start, the selected settings remain on disk. Check `journalctl --user -u voxtype.service` and choose a working preset.

### 3. Bind two commands

Use your compositor's shortcut settings to run `voxtype record toggle` and `qs -n -c voxtype-pulse`. Disable Voxtype's built-in hotkey if the compositor handles it.

For [Hyprland with hyprlang](examples/hyprland.conf), add the following to your config.

```ini
bind = CTRL, space, exec, voxtype record toggle
bind = SUPER ALT, D, exec, qs -n -c voxtype-pulse
```

Tap **Ctrl + Space** once to record and again to transcribe and paste. Open the model picker with **Super + Alt + D** between recordings.

## Customize

- [Pulse.qml](pulse/Pulse.qml) controls the overlay's colors, dimensions, timer and waveform.
- [Presets.qml](picker/Presets.qml) lists the models, device IDs and labels. Change the installed copy or copy it again after editing. To select a preset directly, run `PULSE_PRESET=cpu qs -n -c voxtype-pulse`. The other IDs are `gpu`, `base` and `groq`.
- [Selection.qml](picker/Selection.qml) edits the Whisper mode, local model and inference device. The picker targets the example's Whisper configuration. Multiline TOML strings, custom remote endpoints and conflicting explicit engine selections are unsupported.

Run `qmltestrunner -input tests` with Qt 6 to check the picker. To regenerate the screenshots from sample states, run `qml6 tools/Capture.qml` from the repository root in a graphical session.
