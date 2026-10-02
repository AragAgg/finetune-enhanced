// FineTune/Models/ReverbSettings.swift
import Foundation

struct ReverbSettings: Codable, Equatable {
    var isEnabled: Bool = false
    var roomSize: Float = 0.5      // 0.0 - 1.0
    var damping: Float = 0.5       // 0.0 - 1.0
    var wetDryMix: Float = 0.3     // 0.0 - 1.0 (0 = fully dry, 1 = fully wet)
    var width: Float = 1.0         // 0.0 - 1.0 (stereo spread of reverb tail)
    var freeze: Bool = false       // Infinite sustain mode

    static let `default` = ReverbSettings()

    // Clamped accessors for safety
    var clampedRoomSize: Float { max(0, min(1, roomSize)) }
    var clampedDamping: Float { max(0, min(1, damping)) }
    var clampedWetDryMix: Float { max(0, min(1, wetDryMix)) }
    var clampedWidth: Float { max(0, min(1, width)) }
}
