// FineTune/Models/SpatialSettings.swift
import Foundation

struct SpatialSettings: Codable, Equatable {
    var isEnabled: Bool = false
    var width: Float = 100.0          // 0 - 200 (percent; 100 = normal stereo, 0 = mono, 200 = extra wide)
    var crossfeedAmount: Float = 0.0  // 0.0 - 1.0

    static let `default` = SpatialSettings()

    // Clamped accessors for safety
    var clampedWidth: Float { max(0, min(200, width)) }
    var clampedCrossfeedAmount: Float { max(0, min(1, crossfeedAmount)) }
}
