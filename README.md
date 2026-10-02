<img src="assets/icon.png" width="150" height="150" alt="FineTune app icon" align="left"/>

# FineTune Enhanced

FineTune Enhanced is an experimental fork of [FineTune](https://github.com/ronitsingh10/FineTune), a macOS menu-bar app for controlling audio per application. It keeps FineTune's volume, boost, device routing, equalizer, and AutoEQ controls, and adds per-app reverb and stereo spatial controls.

<br clear="all"/>

> This repository builds from source. It does not publish a signed or notarized release.

## Changes from FineTune

This fork starts from upstream commit [`ca4dc48`](https://github.com/ronitsingh10/FineTune/commit/ca4dc48) and adds the following work:

- **Per-app reverb.** A Freeverb-based processor provides room size, damping, wet and dry mix, stereo width, freeze mode, and presets.
- **Per-app spatial processing.** Mid-side processing controls stereo width from mono to 200%. Optional delayed, low-pass crossfeed simulates speaker bleed when you use headphones.
- **One audio-effects panel.** Each active or pinned app row has tabs for EQ, Reverb, and Spatial controls.
- **Persistent settings.** FineTune stores reverb and spatial settings with each app's existing volume, routing, and EQ settings.
- **Audio pipeline integration.** Reverb runs after EQ and AutoEQ. Spatial processing follows reverb, before the soft limiter. Device crossfades copy both processors to the secondary tap.
- **Tests and local build commands.** Processor tests cover bypass behavior, spatial width, crossfeed, reverb response, presets, freeze mode, and sample-rate changes. The included `Makefile` builds and tests the app.

The upstream features remain available, including per-app volume and mute, gain boost, multi-device output, pinned and ignored apps, a 10-band EQ, AutoEQ correction, input controls, Bluetooth controls, DDC monitor control, and URL schemes.

## Requirements

- macOS 14.2 or later
- Xcode with the macOS SDK and command-line tools
- Screen and System Audio Recording permission at runtime

Swift Package Manager resolves FluidMenuBarExtra, Sparkle, and test dependencies when you first open or build the project.

## Build and run

Clone the repository and build an unsigned debug app:

```bash
git clone https://github.com/AragAgg/finetune-enhanced.git
cd finetune-enhanced
make build
open .build/Build/Products/Debug/FineTune.app
```

You can also open `FineTune.xcodeproj` in Xcode, select the **FineTune** scheme, and run the app.

At first launch, grant **Screen and System Audio Recording** permission. Start audio in an app, select FineTune in the menu bar, and expand the app row. Use the **EQ**, **Reverb**, and **Spatial** tabs to configure its processing. FineTune saves settings by application identifier, including settings for pinned apps that are not running.

To build an unsigned release app, run:

```bash
make build-release
open .build/Build/Products/Release/FineTune.app
```

`make install` builds the release configuration and replaces `/Applications/FineTune.app` if that path already exists.

## Test

Run the unit tests with:

```bash
make test
```

The audio processors operate on stereo interleaved `Float32` buffers. Reverb and spatial processing remain bypassed until you enable them for an app.

## Documentation

- [`wiki/architecture.md`](wiki/architecture.md) describes the runtime components and audio path.
- [`wiki/changes.md`](wiki/changes.md) records the fork's changes from the upstream commit.
- [`guide/autoeq.md`](guide/autoeq.md) documents upstream AutoEQ support.
- [`guide/url-schemes.md`](guide/url-schemes.md) lists automation URLs.
- [`guide/troubleshooting.md`](guide/troubleshooting.md) covers common permission and audio problems.

After you install `plasma-wiki`, run `wiki map`, `wiki read architecture`, or `wiki read changes` from this repository to browse the indexed project notes.

## Upstream project and license

Ronit Singh created and maintains the original [ronitsingh10/FineTune](https://github.com/ronitsingh10/FineTune) project. This fork retains the original source, assets, documentation, copyright notices, and GPL license. The reverb implementation adapts Jezar's public-domain Freeverb algorithm.

FineTune Enhanced is distributed under the [GNU General Public License v3.0](LICENSE). This fork is independent and is not an official FineTune release. Report upstream issues to the original project only after reproducing them without this fork's changes.
