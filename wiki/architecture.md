---
name: architecture
title: Architecture
desc: Describes the app runtime, state ownership, audio taps, processing order, and user interface.
tags: [architecture, audio, swift]
sources: []
created: 2026-10-02T21:00:20Z
updated: 2026-10-02T21:00:20Z
---

# Architecture

FineTune Enhanced is a SwiftUI menu-bar app built on Core Audio process taps. `FineTuneApp` creates the settings, permission, AutoEQ, and audio-engine objects. `MenuBarPopupView` observes the engine and renders devices and applications.

## Runtime ownership

`FineTuneApp` owns one `AudioEngine`. The engine coordinates process discovery, audio devices, volume monitoring, routing, process taps, and persisted settings. `SettingsManager` encodes app and device settings to a property-list file and debounces writes.

`AudioProcessMonitor` discovers applications that produce audio. `AudioDeviceMonitor` and `DeviceVolumeMonitor` track Core Audio devices and their volume state. Bluetooth and DDC controllers provide device-specific controls.

## Per-app audio path

`AudioEngine` creates a `ProcessTapController` for each application under FineTune's control. The controller receives stereo interleaved `Float32` samples from a Core Audio process tap and applies this order:

1. Per-app gain and mute handling.
2. The 10-band `EQProcessor`.
3. Device AutoEQ correction through `AutoEQProcessor`.
4. `ReverbProcessor` when reverb is enabled.
5. `SpatialProcessor` when spatial processing is enabled.
6. `SoftLimiter` before samples reach the selected output device.

The controller keeps a second processor set during device transitions. `CrossfadeOrchestrator` moves output between the primary and secondary taps without dropping the effect settings.

## Reverb

`ReverbProcessor` adapts the Freeverb structure for real-time stereo buffers. Each channel uses eight parallel comb filters followed by four serial all-pass filters. Room size controls feedback, damping controls a low-pass stage in each feedback path, and the wet mix combines the two reverb channels according to the configured width. Freeze mode removes new input and sets feedback to sustain the existing delay state.

The processor allocates delay lines during setup, not in `process(buffer:frameCount:)`. A sample-rate change rebuilds delay lengths outside the audio callback and reapplies the current settings.

## Spatial processing

`SpatialProcessor` first converts left and right samples to mid and side signals. It scales the side signal from 0% for mono through 100% for the original stereo image to 200% for extra width.

Crossfeed writes each channel to a fixed ring buffer. After a short delay, a one-pole low-pass filter attenuates the opposite channel before mixing it into each ear. The delay approximates interaural timing, and the filter approximates high-frequency attenuation around the head.

## Settings and interface

`SettingsManager.StoredSettings` maps an application's persistence identifier to `EQSettings`, `ReverbSettings`, and `SpatialSettings`. The engine loads those values when it creates a tap and keeps them for pinned applications that are not running.

`AppRow` and `InactiveAppRow` share `AudioPanelTab`. Their expanded content switches among `EQPanelView`, `ReverbPanelView`, and `SpatialPanelView`. Each panel changes local SwiftUI state and sends the new value to `AudioEngine`, which updates both the active processor and persisted settings.

## Source map

- `FineTune/FineTuneApp.swift` creates the app-wide objects.
- `FineTune/Audio/Engine/AudioEngine.swift` coordinates devices, applications, taps, and settings.
- `FineTune/Audio/Engine/ProcessTapController.swift` runs the real-time processing chain.
- `FineTune/Audio/Reverb/` contains the reverb processor.
- `FineTune/Audio/Spatial/` contains stereo width and crossfeed processing.
- `FineTune/Settings/SettingsManager.swift` persists settings.
- `FineTune/Views/` contains the SwiftUI menu and effect panels.
- `FineTuneTests/` covers processors, settings, the pipeline, and signal behavior.
