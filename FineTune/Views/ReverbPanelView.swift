// FineTune/Views/ReverbPanelView.swift
import SwiftUI

struct ReverbPanelView: View {
    @Binding var settings: ReverbSettings
    let onPresetSelected: (ReverbPreset) -> Void
    let onSettingsChanged: (ReverbSettings) -> Void

    private var currentPreset: ReverbPreset? {
        ReverbPreset.allCases.first { preset in
            let p = preset.settings
            return p.roomSize == settings.roomSize
                && p.damping == settings.damping
                && p.wetDryMix == settings.wetDryMix
                && p.width == settings.width
                && p.freeze == settings.freeze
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
                    Text("Reverb")
                        .font(DesignTokens.Typography.pickerText)
                        .foregroundStyle(.primary)
                }

                Spacer()

                HStack(spacing: DesignTokens.Spacing.sm) {
                    Text("Preset")
                        .font(DesignTokens.Typography.pickerText)
                        .foregroundStyle(DesignTokens.Colors.textSecondary)

                    ReverbPresetPicker(
                        selectedPreset: currentPreset,
                        onPresetSelected: onPresetSelected
                    )
                }
            }
            .zIndex(1)

            // Controls
            VStack(spacing: 10) {
                reverbSlider(label: "Room Size", value: $settings.roomSize)
                reverbSlider(label: "Damping", value: $settings.damping)
                reverbSlider(label: "Mix", value: $settings.wetDryMix)
                reverbSlider(label: "Width", value: $settings.width)

                // Freeze toggle
                HStack {
                    Text("Freeze")
                        .font(DesignTokens.Typography.pickerText)
                        .foregroundStyle(DesignTokens.Colors.textSecondary)
                    Spacer()
                    Toggle("", isOn: $settings.freeze)
                        .toggleStyle(.switch)
                        .scaleEffect(0.7)
                        .labelsHidden()
                        .onChange(of: settings.freeze) { _, _ in
                            onSettingsChanged(settings)
                        }
                }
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

    private func reverbSlider(label: String, value: Binding<Float>) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(DesignTokens.Typography.pickerText)
                .foregroundStyle(DesignTokens.Colors.textSecondary)
                .frame(width: 70, alignment: .leading)

            LiquidGlassSlider(
                value: Binding(
                    get: { Double(value.wrappedValue) },
                    set: { newVal in
                        value.wrappedValue = Float(newVal)
                        onSettingsChanged(settings)
                    }
                ),
                in: 0...1
            )

            Text("\(Int(value.wrappedValue * 100))%")
                .font(DesignTokens.Typography.eqLabel)
                .foregroundStyle(DesignTokens.Colors.textTertiary)
                .frame(width: 32, alignment: .trailing)
                .monospacedDigit()
        }
    }
}

#Preview {
    VStack {
        ReverbPanelView(
            settings: .constant(ReverbSettings(isEnabled: true, roomSize: 0.5, damping: 0.5, wetDryMix: 0.3, width: 1.0)),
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
