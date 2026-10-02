// FineTune/Views/Rows/AppRow.swift
import SwiftUI

enum AudioPanelTab: String, CaseIterable {
    case eq = "EQ"
    case reverb = "Reverb"
    case spatial = "Spatial"

    var iconName: String {
        switch self {
        case .eq:      return "slider.horizontal.3"
        case .reverb:  return "waveform.path"
        case .spatial: return "speaker.wave.2"
        }
    }
}

/// A row displaying an app with volume controls and VU meter
/// Used in the Apps section
struct AppRow: View {
    let app: AudioApp
    let volume: Float  // Linear gain 0-1 (boost applied separately)
    let audioLevel: Float
    let devices: [AudioDevice]
    let selectedDeviceUID: String  // For single mode
    let selectedDeviceUIDs: Set<String>  // For multi mode
    let isFollowingDefault: Bool
    let defaultDeviceUID: String?
    let deviceSelectionMode: DeviceSelectionMode
    let isMutedExternal: Bool  // Mute state from AudioEngine
    let boost: BoostLevel
    let onBoostChange: (BoostLevel) -> Void
    let onVolumeChange: (Float) -> Void
    let onMuteChange: (Bool) -> Void
    let onDeviceSelected: (String) -> Void  // Single mode
    let onDevicesSelected: (Set<String>) -> Void  // Multi mode
    let onDeviceModeChange: (DeviceSelectionMode) -> Void
    let onSelectFollowDefault: () -> Void
    let onAppActivate: () -> Void
    let eqSettings: EQSettings
    let onEQChange: (EQSettings) -> Void
    let reverbSettings: ReverbSettings
    let onReverbChange: (ReverbSettings) -> Void
    let spatialSettings: SpatialSettings
    let onSpatialChange: (SpatialSettings) -> Void
    let isEQExpanded: Bool
    let onEQToggle: () -> Void

    @State private var isIconHovered = false
    @State private var localEQSettings: EQSettings
    @State private var localReverbSettings: ReverbSettings
    @State private var localSpatialSettings: SpatialSettings
    @State private var selectedTab: AudioPanelTab = .eq

    init(
        app: AudioApp,
        volume: Float,
        audioLevel: Float = 0,
        devices: [AudioDevice],
        selectedDeviceUID: String,
        selectedDeviceUIDs: Set<String> = [],
        isFollowingDefault: Bool = true,
        defaultDeviceUID: String? = nil,
        deviceSelectionMode: DeviceSelectionMode = .single,
        isMuted: Bool = false,
        boost: BoostLevel = .x1,
        onBoostChange: @escaping (BoostLevel) -> Void = { _ in },
        onVolumeChange: @escaping (Float) -> Void,
        onMuteChange: @escaping (Bool) -> Void,
        onDeviceSelected: @escaping (String) -> Void,
        onDevicesSelected: @escaping (Set<String>) -> Void = { _ in },
        onDeviceModeChange: @escaping (DeviceSelectionMode) -> Void = { _ in },
        onSelectFollowDefault: @escaping () -> Void = {},
        onAppActivate: @escaping () -> Void = {},
        eqSettings: EQSettings = EQSettings(),
        onEQChange: @escaping (EQSettings) -> Void = { _ in },
        reverbSettings: ReverbSettings = ReverbSettings(),
        onReverbChange: @escaping (ReverbSettings) -> Void = { _ in },
        spatialSettings: SpatialSettings = SpatialSettings(),
        onSpatialChange: @escaping (SpatialSettings) -> Void = { _ in },
        isEQExpanded: Bool = false,
        onEQToggle: @escaping () -> Void = {}
    ) {
        self.app = app
        self.volume = volume
        self.audioLevel = audioLevel
        self.devices = devices
        self.selectedDeviceUID = selectedDeviceUID
        self.selectedDeviceUIDs = selectedDeviceUIDs
        self.isFollowingDefault = isFollowingDefault
        self.defaultDeviceUID = defaultDeviceUID
        self.deviceSelectionMode = deviceSelectionMode
        self.isMutedExternal = isMuted
        self.boost = boost
        self.onBoostChange = onBoostChange
        self.onVolumeChange = onVolumeChange
        self.onMuteChange = onMuteChange
        self.onDeviceSelected = onDeviceSelected
        self.onDevicesSelected = onDevicesSelected
        self.onDeviceModeChange = onDeviceModeChange
        self.onSelectFollowDefault = onSelectFollowDefault
        self.onAppActivate = onAppActivate
        self.eqSettings = eqSettings
        self.onEQChange = onEQChange
        self.reverbSettings = reverbSettings
        self.onReverbChange = onReverbChange
        self.spatialSettings = spatialSettings
        self.onSpatialChange = onSpatialChange
        self.isEQExpanded = isEQExpanded
        self.onEQToggle = onEQToggle
        // Initialize local state for reactive UI updates
        self._localEQSettings = State(initialValue: eqSettings)
        self._localReverbSettings = State(initialValue: reverbSettings)
        self._localSpatialSettings = State(initialValue: spatialSettings)
    }

    var body: some View {
        ExpandableGlassRow(isExpanded: isEQExpanded) {
            // Header: Main row content (always visible)
            HStack(spacing: DesignTokens.Spacing.sm) {
                // VU Meter
                VUMeter(level: audioLevel, isMuted: isMutedExternal || volume == 0)

                // App icon - clickable to activate app
                Button(action: onAppActivate) {
                    Image(nsImage: app.icon)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: DesignTokens.Dimensions.rowContentHeight - 4, height: DesignTokens.Dimensions.rowContentHeight - 4)
                        .opacity(isIconHovered ? 0.7 : 1.0)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open \(app.name)")
                .onHover { hovering in
                    isIconHovered = hovering
                    if hovering {
                        NSCursor.pointingHand.push()
                    } else {
                        NSCursor.pop()
                    }
                }

                // App name - expands to fill available space
                Text(app.name)
                    .font(DesignTokens.Typography.rowName)
                    .lineLimit(1)
                    .help(app.name)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // Shared controls section
                AppRowControls(
                    volume: volume,
                    isMuted: isMutedExternal,
                    devices: devices,
                    selectedDeviceUID: selectedDeviceUID,
                    selectedDeviceUIDs: selectedDeviceUIDs,
                    isFollowingDefault: isFollowingDefault,
                    defaultDeviceUID: defaultDeviceUID,
                    deviceSelectionMode: deviceSelectionMode,
                    boost: boost,
                    isEQExpanded: isEQExpanded,
                    onVolumeChange: onVolumeChange,
                    onMuteChange: onMuteChange,
                    onBoostChange: onBoostChange,
                    onDeviceSelected: onDeviceSelected,
                    onDevicesSelected: onDevicesSelected,
                    onDeviceModeChange: onDeviceModeChange,
                    onSelectFollowDefault: onSelectFollowDefault,
                    onEQToggle: onEQToggle
                )
            }
            .frame(height: DesignTokens.Dimensions.rowContentHeight)
        } expandedContent: {
            VStack(spacing: 0) {
                // Tab bar
                HStack(spacing: 4) {
                    ForEach(AudioPanelTab.allCases, id: \.self) { tab in
                        Button {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                selectedTab = tab
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: tab.iconName)
                                    .font(.system(size: 9))
                                Text(tab.rawValue)
                                    .font(.system(size: 10, weight: .medium))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                selectedTab == tab
                                    ? Color.accentColor.opacity(0.2)
                                    : Color.clear
                            )
                            .clipShape(Capsule())
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(selectedTab == tab ? Color.accentColor : DesignTokens.Colors.textSecondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.top, DesignTokens.Spacing.sm)
                .padding(.bottom, 2)

                // Panel content
                switch selectedTab {
                case .eq:
                    EQPanelView(
                        settings: $localEQSettings,
                        onPresetSelected: { preset in
                            localEQSettings = preset.settings
                            onEQChange(preset.settings)
                        },
                        onSettingsChanged: { settings in
                            onEQChange(settings)
                        }
                    )
                case .reverb:
                    ReverbPanelView(
                        settings: $localReverbSettings,
                        onPresetSelected: { preset in
                            localReverbSettings = preset.settings
                            onReverbChange(preset.settings)
                        },
                        onSettingsChanged: { settings in
                            onReverbChange(settings)
                        }
                    )
                case .spatial:
                    SpatialPanelView(
                        settings: $localSpatialSettings,
                        onPresetSelected: { preset in
                            localSpatialSettings = preset.settings
                            onSpatialChange(preset.settings)
                        },
                        onSettingsChanged: { settings in
                            onSpatialChange(settings)
                        }
                    )
                }
            }
        }
        .onChange(of: eqSettings) { _, newValue in
            localEQSettings = newValue
        }
        .onChange(of: reverbSettings) { _, newValue in
            localReverbSettings = newValue
        }
        .onChange(of: spatialSettings) { _, newValue in
            localSpatialSettings = newValue
        }
    }
}

// MARK: - Previews

#Preview("App Row") {
    PreviewContainer {
        VStack(spacing: 4) {
            AppRow(
                app: MockData.sampleApps[0],
                volume: 1.0,
                audioLevel: 0.65,
                devices: MockData.sampleDevices,
                selectedDeviceUID: MockData.sampleDevices[0].uid,
                onVolumeChange: { _ in },
                onMuteChange: { _ in },
                onDeviceSelected: { _ in }
            )

            AppRow(
                app: MockData.sampleApps[1],
                volume: 0.5,
                audioLevel: 0.25,
                devices: MockData.sampleDevices,
                selectedDeviceUID: MockData.sampleDevices[1].uid,
                onVolumeChange: { _ in },
                onMuteChange: { _ in },
                onDeviceSelected: { _ in }
            )

            AppRow(
                app: MockData.sampleApps[2],
                volume: 1.5,
                audioLevel: 0.85,
                devices: MockData.sampleDevices,
                selectedDeviceUID: MockData.sampleDevices[2].uid,
                onVolumeChange: { _ in },
                onMuteChange: { _ in },
                onDeviceSelected: { _ in }
            )
        }
    }
}

#Preview("App Row - Multiple Apps") {
    PreviewContainer {
        VStack(spacing: 4) {
            ForEach(MockData.sampleApps) { app in
                AppRow(
                    app: app,
                    volume: Float.random(in: 0.5...1.5),
                    audioLevel: Float.random(in: 0...0.8),
                    devices: MockData.sampleDevices,
                    selectedDeviceUID: MockData.sampleDevices.randomElement()!.uid,
                    onVolumeChange: { _ in },
                    onMuteChange: { _ in },
                    onDeviceSelected: { _ in }
                )
            }
        }
    }
}
