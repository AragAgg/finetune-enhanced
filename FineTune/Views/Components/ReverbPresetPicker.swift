// FineTune/Views/Components/ReverbPresetPicker.swift
import SwiftUI

struct ReverbPresetPicker: View {
    let selectedPreset: ReverbPreset?
    let onPresetSelected: (ReverbPreset) -> Void

    var body: some View {
        GroupedDropdownMenu(
            sections: Array(ReverbPresetCategory.allCases),
            itemsForSection: { ReverbPreset.presets(for: $0) },
            sectionTitle: { $0.rawValue },
            selectedItem: selectedPreset,
            maxHeight: 280,
            width: 110,
            popoverWidth: 160,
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
