# Headset Voice Filter Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Provide a filtered microphone for the analog Fuxi-H3, reducing noise and headset echo without microphone playback.

**Architecture:** Run PipeWire's WebRTC echo cancellation in monitor mode, followed by RNNoise, as a user service. Bind capture and playback reference to the existing analog nodes, expose a virtual source, and select it as the default input. Store the service and its configuration through Home Manager.

**Tech Stack:** NixOS, Home Manager, PipeWire 1.6.6, WebRTC audio processing, RNNoise LADSPA 1.10.

**Spec:** `docs/superpowers/specs/2026-10-24-headset-voice-filter-design.md`

## Global Constraints

- Capture only the physical analog microphone; use analog playback solely as echo reference.
- Enable RNNoise/high-pass filtering, disable WebRTC noise suppression and automatic gain control.
- Do not connect microphone output to headphones or record test audio.
- Preserve unrelated working-tree changes and avoid applying a full system rebuild.

## Review Focus

- Avoid connecting the filter capture to its own virtual source.
- Ensure echo reference comes from the headphone sink, not from a microphone.
- Keep the headphone playback path unchanged.
- Retain streams while physical devices are enumerated; inspect missing links with `wpctl`/`pw-dump`.
- Existing applications may require selecting the virtual input manually.

### Task 1: Configure and activate the voice filter

**Files:**
- Create: `home/desktop/voice-filter.nix`
- Modify: `home/desktop/default.nix` (import only)

**Interfaces:**
- Consumes: `alsa_input.pci-0000_00_1f.3.analog-stereo` and `alsa_output.pci-0000_00_1f.3.analog-stereo`.
- Produces: virtual input `voice_filtered`, description `Voz filtrada`, user service `voice-filter`.

- [x] Confirm absence of `voice_filtered` as baseline and verify module options against PipeWire 1.6.6.
- [x] Add a Home Manager module with a store-backed client configuration and user service.
- [x] Evaluate the module with a minimal Nix harness, checking generated configuration and service.
- [x] Start the equivalent configuration as a transient user service without rebuilding the system.
- [x] Inspect source/capture/reference links, service logs and physical playback defaults.
- [x] Set the virtual microphone as default, verify app routing, and explain manual selection if needed.
- [x] Report technical checks separately from the user's assessment of sound quality.

## Execution record

- Worked in the authorized live configuration checkout; preserved all unrelated changes and created no commits.
- Original single WebRTC filter loaded correctly, but the user reported cuts/distortion and remaining headset leakage; it was stopped.
- Metering found approximately 21% clipped samples on the original input. Analog capture was reduced to +10 dB and boost to 0 dB. The inactive alternate capture was restored to its original -16 dB.
- Revised processing uses WebRTC for echo cancellation and RNNoise for noise suppression, with VAD threshold 0 to avoid additional gating. Latest physical/filtered measurements showed 0% clipped samples; this does not certify speech quality.
- Review found a startup enumeration race; `node.linger` now keeps explicitly targeted capture/reference streams available until hardware appears.
- Full Home Manager evaluation and a narrow build of the generated unit/configuration passed. Installed only that generated user unit, enabled it, and added an indirect GC root; did not switch/rebuild the system.
- Live graph checks passed: physical mic → AEC capture, headphone monitor → reference, AEC source → RNNoise capture, final filtered source → active WebRTC application. No microphone-to-headphone links.
- Automated repository suite: 49 tests passed when available Lua was added to PATH. Formatting and diff whitespace checks passed.
- Final user assessment rejected the RNNoise revision: speech still cuts/distorts and headset audio remains audible. Numerical checks did not certify sound quality.
- Rolled back runtime activation: stopped/disabled the service and selected the physical analog input. Removed the module import so a later rebuild does not re-enable the failed experiment. Kept the configuration only as a documented experiment; no recordings were saved.

## Replacement authorized by the user

After the second filter was rejected, the user requested dedicated software
and explicitly said to continue. The replacement is `home/desktop/easyeffects.nix`,
imported from the desktop module. The failed standalone module was removed.

- Installed EasyEffects 8.2.9 from the existing unstable input, including DeepFilterNet.
- Preset Fuxi-H3: echo cancellation without automatic gain/noise suppression, DeepFilterNet with moderate 40 dB attenuation and no gate, and an internal-sidechain limiter at -3 dB without gain boost.
- Routing: fixed analog input and headphone reference, process all inputs but no outputs, microphone monitoring and desktop sharing disabled.
- Initial load verified through live PipeWire graph. First-primary-instance preset loading was not reliable, so ExecStartPost now waits for a responding control server, loads the preset, and confirms its name.
- Independent review identified the need to pin the limiter sidechain and validate server communication; both were addressed.
- Runtime CPU sample with the pipeline active: approximately 43% of one core / 7% of the six-core i5-9600K over three seconds. This is a sample, not a performance guarantee during games.
- Configuration, preset and service were generated with a narrow Nix build. No full NixOS switch was performed. The package is installed in the user profile and the generated service/preset are installed for the current user.
- Final voice quality still requires the user's live assessment.
- Final restart check passed: preset Fuxi-H3 confirmed through the control server and all three processing stages/reference links verified. During UI testing, microphone listening became enabled and the physical input returned to 100%; the actor was not determined. Restored listening off and physical input to 15%, stable over the next three seconds. Asked the user to confirm the app input/automatic-gain settings.
- Repository suite passed 49 tests; formatting and whitespace checks passed. No full system rebuild or unrelated code changes were applied.
- User confirmed the EasyEffects result was very good and requested slightly more gain. Increased DeepFilterNet output gain from 0 to +3 dB live and in the persisted preset/Nix configuration; readback confirmed +3 dB and the limiter still at -3 dB. User had not yet changed the Discord-specific input/automatic gain settings.
