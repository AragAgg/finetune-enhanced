// FineTune/Views/Components/SpatialPresetPicker.swift
import SwiftUI

struct SpatialPresetPicker: View {
    let selectedPreset: SpatialPreset?
    let onPresetSelected: (SpatialPreset) -> Void

    var body: some View {
        DropdownMenu(
            items: SpatialPreset.allCases,
            selectedItem: selectedPreset,
            maxVisibleItems: nil,
            width: 140,
            popoverWidth: 180,
            onSelect: onPresetSelected
        ) { selected in
            Text(selected?.displayName ?? "Custom")
        } itemContent: { preset, isSelected in
            HStack {
                Text(preset.displayName)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
    }
}
