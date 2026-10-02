// FineTune/Views/SpatialPanelView.swift
import SwiftUI

struct SpatialPanelView: View {
    @Binding var settings: SpatialSettings
    let onPresetSelected: (SpatialPreset) -> Void
    let onSettingsChanged: (SpatialSettings) -> Void

    private var currentPreset: SpatialPreset? {
        SpatialPreset.allCases.first { preset in
            preset.settings.width == settings.width
                && preset.settings.crossfeedAmount == settings.crossfeedAmount
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            // Header: Toggle left, Preset right
            HStack {
                HStack(spacing: 6) {
                    Toggle("", isOn: $settings.isEnabled)
                        .toggleStyle(.switch)
                        .scaleEffect(0.7)
                        .labelsHidden()
                        .onChange(of: settings.isEnabled) { _, _ in
                            onSettingsChanged(settings)
                        }
                    Text("Spatial")
                        .font(DesignTokens.Typography.pickerText)
                        .foregroundStyle(.primary)
                }

                Spacer()

                HStack(spacing: DesignTokens.Spacing.sm) {
                    Text("Preset")
                        .font(DesignTokens.Typography.pickerText)
                        .foregroundStyle(DesignTokens.Colors.textSecondary)

                    SpatialPresetPicker(
                        selectedPreset: currentPreset,
                        onPresetSelected: onPresetSelected
                    )
                }
            }
            .zIndex(1)

            // Controls
            VStack(spacing: 10) {
                // Stereo Width (0-200%)
                HStack(spacing: 10) {
                    Text("Width")
                        .font(DesignTokens.Typography.pickerText)
                        .foregroundStyle(DesignTokens.Colors.textSecondary)
                        .frame(width: 70, alignment: .leading)

                    LiquidGlassSlider(
                        value: Binding(
                            get: { Double(settings.width) / 200.0 },
                            set: { newVal in
                                settings.width = Float(newVal * 200.0)
                                onSettingsChanged(settings)
                            }
                        ),
                        in: 0...1,
                        showUnityMarker: true  // Center mark at 100% (0.5 on slider)
                    )

                    Text("\(Int(settings.width))%")
                        .font(DesignTokens.Typography.eqLabel)
                        .foregroundStyle(DesignTokens.Colors.textTertiary)
                        .frame(width: 32, alignment: .trailing)
                        .monospacedDigit()
                }

                // Crossfeed
                HStack(spacing: 10) {
                    Text("Crossfeed")
                        .font(DesignTokens.Typography.pickerText)
                        .foregroundStyle(DesignTokens.Colors.textSecondary)
                        .frame(width: 70, alignment: .leading)

                    LiquidGlassSlider(
                        value: Binding(
                            get: { Double(settings.crossfeedAmount) },
                            set: { newVal in
                                settings.crossfeedAmount = Float(newVal)
                                onSettingsChanged(settings)
                            }
                        ),
                        in: 0...1
                    )

                    Text("\(Int(settings.crossfeedAmount * 100))%")
                        .font(DesignTokens.Typography.eqLabel)
                        .foregroundStyle(DesignTokens.Colors.textTertiary)
                        .frame(width: 32, alignment: .trailing)
                        .monospacedDigit()
                }

                Text("Crossfeed simulates speaker listening on headphones")
                    .font(.system(size: 9))
                    .foregroundStyle(DesignTokens.Colors.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .opacity(settings.isEnabled ? 1.0 : 0.3)
            .allowsHitTesting(settings.isEnabled)
            .animation(.easeInOut(duration: 0.2), value: settings.isEnabled)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background {
            RoundedRectangle(cornerRadius: 10)
                .fill(DesignTokens.Colors.recessedBackground)
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 4)
    }
}

#Preview {
    VStack {
        SpatialPanelView(
            settings: .constant(SpatialSettings(isEnabled: true, width: 150, crossfeedAmount: 0.3)),
            onPresetSelected: { _ in },
            onSettingsChanged: { _ in }
        )
    }
    .padding(.horizontal, DesignTokens.Spacing.sm)
    .padding(.vertical, DesignTokens.Spacing.xs)
    .background {
        RoundedRectangle(cornerRadius: DesignTokens.Dimensions.rowRadius)
            .fill(DesignTokens.Colors.recessedBackground)
    }
    .frame(width: 550)
    .padding()
    .background(Color.black)
}
