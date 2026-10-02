---
name: changes
title: Changes from upstream FineTune
desc: Records the added reverb, spatial audio, interface, persistence, test, and build work.
tags: [fork, changes, audio]
sources: [https://github.com/ronitsingh10/FineTune]
created: 2026-10-02T21:00:20Z
updated: 2026-10-02T21:00:20Z
---

# Changes from upstream FineTune

This repository is based on `ronitsingh10/FineTune` at commit `ca4dc48`. The copied source contained the following local changes relative to that commit.

## Reverb processing

The fork adds `ReverbSettings`, presets, a picker, a SwiftUI panel, processor tests, and `ReverbProcessor`. The processor uses a Freeverb-style bank of comb and all-pass filters. Users can set room size, damping, wet mix, stereo width, and freeze mode for each application.

## Spatial processing

The fork adds `SpatialSettings`, presets, a picker, a SwiftUI panel, processor tests, and `SpatialProcessor`. Width uses mid-side scaling. Crossfeed uses delayed and low-pass-filtered opposite-channel audio to reduce hard headphone separation.

## Pipeline and device transitions

`ProcessTapControlling` accepts reverb and spatial updates. `ProcessTapController` creates both processors with the EQ processors, updates them when the output sample rate changes, and runs them before the limiter. It also duplicates their settings for a secondary tap during a device crossfade and delays disposal of the old processors until the audio callback has stopped using them.

## Persistence

`SettingsManager.StoredSettings` adds dictionaries for reverb and spatial values keyed by an application's persistence identifier. The cleanup and reset paths include both dictionaries. `AudioEngine` loads the values when it creates a tap and exposes accessors for active and inactive pinned applications.

## Interface

Active and inactive app rows replace the EQ-only expanded area with **EQ**, **Reverb**, and **Spatial** tabs. The reverb panel contains an enable switch, preset picker, four parameter sliders, and freeze control. The spatial panel contains an enable switch, preset picker, width slider, and crossfeed slider.

## Tests and build commands

`ReverbProcessorTests` checks disabled passthrough, impulse response, freeze behavior, presets, and sample-rate changes. `SpatialProcessorTests` checks disabled passthrough, mono, unchanged stereo, increased width, crossfeed, and sample-rate changes. `ProcessingPipelineTests` accepts both new processors in its processing helper.

The fork adds a `Makefile` with debug build, release build, install, test, and clean targets. It also includes a source-build installer script. The installer script still points to the original upstream URL, so it does not install this fork unless that URL is changed.

## Unchanged upstream capabilities

The original FineTune code still supplies per-app volume, mute, gain boost, device routing, multiple outputs, EQ, AutoEQ, input controls, Bluetooth controls, DDC monitor volume, update handling, and URL automation. The fork retains the upstream GPLv3 license and project documentation.
