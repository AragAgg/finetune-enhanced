// FineTune/Models/SpatialPreset.swift
import Foundation

enum SpatialPreset: String, CaseIterable, Identifiable {
    case mono
    case narrow
    case normal
    case wide
    case extraWide
    case headphoneCrossfeed
    case speakerSimulation

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .mono:               return "Mono"
        case .narrow:             return "Narrow"
        case .normal:             return "Normal"
        case .wide:               return "Wide"
        case .extraWide:          return "Extra Wide"
        case .headphoneCrossfeed: return "Headphone Crossfeed"
        case .speakerSimulation:  return "Speaker Simulation"
        }
    }

    var settings: SpatialSettings {
        switch self {
        case .mono:               return SpatialSettings(isEnabled: true, width: 0, crossfeedAmount: 0)
        case .narrow:             return SpatialSettings(isEnabled: true, width: 50, crossfeedAmount: 0)
        case .normal:             return SpatialSettings(isEnabled: true, width: 100, crossfeedAmount: 0)
        case .wide:               return SpatialSettings(isEnabled: true, width: 150, crossfeedAmount: 0)
        case .extraWide:          return SpatialSettings(isEnabled: true, width: 200, crossfeedAmount: 0)
        case .headphoneCrossfeed: return SpatialSettings(isEnabled: true, width: 100, crossfeedAmount: 0.6)
        case .speakerSimulation:  return SpatialSettings(isEnabled: true, width: 90, crossfeedAmount: 0.8)
        }
    }
}
