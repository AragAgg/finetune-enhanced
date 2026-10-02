// FineTune/Models/ReverbPreset.swift
import Foundation

enum ReverbPresetCategory: String, CaseIterable, Identifiable {
    case rooms = "Rooms"
    case halls = "Halls"
    case plates = "Plates"
    case creative = "Creative"

    var id: String { rawValue }
}

enum ReverbPreset: String, CaseIterable, Identifiable {
    // Rooms
    case smallRoom
    case mediumRoom
    case largeRoom
    case bedroom
    case studio

    // Halls
    case concertHall
    case cathedral
    case arena

    // Plates
    case brightPlate
    case warmPlate
    case darkPlate

    // Creative
    case shimmer
    case ethereal
    case frozen

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .smallRoom:   return "Small Room"
        case .mediumRoom:  return "Medium Room"
        case .largeRoom:   return "Large Room"
        case .bedroom:     return "Bedroom"
        case .studio:      return "Studio"
        case .concertHall: return "Concert Hall"
        case .cathedral:   return "Cathedral"
        case .arena:       return "Arena"
        case .brightPlate: return "Bright Plate"
        case .warmPlate:   return "Warm Plate"
        case .darkPlate:   return "Dark Plate"
        case .shimmer:     return "Shimmer"
        case .ethereal:    return "Ethereal"
        case .frozen:      return "Frozen"
        }
    }

    var category: ReverbPresetCategory {
        switch self {
        case .smallRoom, .mediumRoom, .largeRoom, .bedroom, .studio:
            return .rooms
        case .concertHall, .cathedral, .arena:
            return .halls
        case .brightPlate, .warmPlate, .darkPlate:
            return .plates
        case .shimmer, .ethereal, .frozen:
            return .creative
        }
    }

    var settings: ReverbSettings {
        switch self {
        case .smallRoom:   return ReverbSettings(isEnabled: true, roomSize: 0.3, damping: 0.7, wetDryMix: 0.2, width: 0.8)
        case .mediumRoom:  return ReverbSettings(isEnabled: true, roomSize: 0.5, damping: 0.5, wetDryMix: 0.3, width: 0.9)
        case .largeRoom:   return ReverbSettings(isEnabled: true, roomSize: 0.7, damping: 0.4, wetDryMix: 0.35, width: 1.0)
        case .bedroom:     return ReverbSettings(isEnabled: true, roomSize: 0.35, damping: 0.65, wetDryMix: 0.15, width: 0.7)
        case .studio:      return ReverbSettings(isEnabled: true, roomSize: 0.4, damping: 0.6, wetDryMix: 0.25, width: 0.85)
        case .concertHall: return ReverbSettings(isEnabled: true, roomSize: 0.85, damping: 0.3, wetDryMix: 0.4, width: 1.0)
        case .cathedral:   return ReverbSettings(isEnabled: true, roomSize: 0.95, damping: 0.2, wetDryMix: 0.45, width: 1.0)
        case .arena:       return ReverbSettings(isEnabled: true, roomSize: 0.9, damping: 0.25, wetDryMix: 0.5, width: 1.0)
        case .brightPlate: return ReverbSettings(isEnabled: true, roomSize: 0.6, damping: 0.1, wetDryMix: 0.35, width: 1.0)
        case .warmPlate:   return ReverbSettings(isEnabled: true, roomSize: 0.65, damping: 0.5, wetDryMix: 0.3, width: 0.9)
        case .darkPlate:   return ReverbSettings(isEnabled: true, roomSize: 0.7, damping: 0.8, wetDryMix: 0.3, width: 0.85)
        case .shimmer:     return ReverbSettings(isEnabled: true, roomSize: 0.85, damping: 0.15, wetDryMix: 0.55, width: 1.0)
        case .ethereal:    return ReverbSettings(isEnabled: true, roomSize: 0.9, damping: 0.1, wetDryMix: 0.6, width: 1.0)
        case .frozen:      return ReverbSettings(isEnabled: true, roomSize: 1.0, damping: 0.0, wetDryMix: 0.5, width: 1.0, freeze: true)
        }
    }

    static func presets(for category: ReverbPresetCategory) -> [ReverbPreset] {
        allCases.filter { $0.category == category }
    }
}
