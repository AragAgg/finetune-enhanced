// FineTune/Audio/Reverb/ReverbProcessor.swift
import Foundation

/// Freeverb-based algorithmic reverb processor.
/// Architecture: 8 parallel comb filters → 4 series allpass filters, per stereo channel.
/// All processing is RT-safe: no allocations, locks, or logging in `process()`.
///
/// Reference: Jezar's Freeverb (public domain), adapted for stereo interleaved Float32.
final class ReverbProcessor: @unchecked Sendable {

    // MARK: - RT-Safe State (read from HAL I/O thread)

    nonisolated(unsafe) private var _isEnabled: Bool = false
    nonisolated(unsafe) private var _wet1: Float = 0
    nonisolated(unsafe) private var _wet2: Float = 0
    nonisolated(unsafe) private var _dry: Float = 1.0
    nonisolated(unsafe) private var _roomSize: Float = 0.5
    nonisolated(unsafe) private var _damping: Float = 0.5
    nonisolated(unsafe) private var _width: Float = 1.0
    nonisolated(unsafe) private var _freeze: Bool = false

    // Comb filter state (8 per channel)
    nonisolated(unsafe) private var combsL: [CombFilter] = []
    nonisolated(unsafe) private var combsR: [CombFilter] = []

    // Allpass filter state (4 per channel)
    nonisolated(unsafe) private var allpassesL: [AllpassFilter] = []
    nonisolated(unsafe) private var allpassesR: [AllpassFilter] = []

    private var sampleRate: Double

    // MARK: - Current settings (for secondary tap cloning)

    private(set) var currentSettings: ReverbSettings?

    var isEnabled: Bool { _isEnabled }

    // MARK: - Freeverb Constants

    private static let fixedGain: Float = 0.015
    private static let scalewet: Float = 3.0
    private static let scaledry: Float = 2.0
    private static let scaleRoom: Float = 0.28
    private static let offsetRoom: Float = 0.7
    private static let scaleDamp: Float = 0.4
    private static let stereoSpread: Int = 23

    // Base comb filter delay sizes at 44100 Hz
    private static let combTuningsBase: [Int] = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617]
    // Base allpass filter delay sizes at 44100 Hz
    private static let allpassTuningsBase: [Int] = [556, 441, 341, 225]

    // MARK: - Init

    init(sampleRate: Double) {
        self.sampleRate = sampleRate
        buildFilters(sampleRate: sampleRate)
    }

    deinit {
        destroyFilters()
    }

    // MARK: - Settings (main thread only)

    func updateSettings(_ settings: ReverbSettings) {
        currentSettings = settings
        _isEnabled = settings.isEnabled

        guard settings.isEnabled else { return }

        let freeze = settings.freeze

        // Compute derived parameters
        let roomSizeScaled: Float
        let dampingScaled: Float
        let feedback: Float

        if freeze {
            roomSizeScaled = 1.0
            dampingScaled = 0.0
            feedback = 1.0
        } else {
            roomSizeScaled = settings.roomSize * Self.scaleRoom + Self.offsetRoom
            dampingScaled = settings.damping * Self.scaleDamp
            feedback = roomSizeScaled
        }

        // Update comb filters
        for i in 0..<combsL.count {
            combsL[i].feedback = feedback
            combsL[i].damp1 = 1.0 - dampingScaled
            combsL[i].damp2 = dampingScaled
        }
        for i in 0..<combsR.count {
            combsR[i].feedback = feedback
            combsR[i].damp1 = 1.0 - dampingScaled
            combsR[i].damp2 = dampingScaled
        }

        // Update allpass feedback
        for i in 0..<allpassesL.count {
            allpassesL[i].feedback = 0.5
        }
        for i in 0..<allpassesR.count {
            allpassesR[i].feedback = 0.5
        }

        // Compute wet/dry mix with width
        let wet = settings.wetDryMix * Self.scalewet
        let width = settings.width

        _wet1 = wet * (width / 2.0 + 0.5)
        _wet2 = wet * ((1.0 - width) / 2.0)
        _dry = (1.0 - settings.wetDryMix) * Self.scaledry
        _width = width
        _roomSize = settings.roomSize
        _damping = settings.damping
        _freeze = freeze
    }

    // MARK: - RT-Safe Audio Processing

    /// Process stereo interleaved Float32 buffer in-place.
    /// Called from CoreAudio HAL I/O thread — MUST be RT-safe.
    func process(buffer: UnsafeMutablePointer<Float>, frameCount: Int) {
        guard _isEnabled, frameCount > 0 else { return }

        let wet1 = _wet1
        let wet2 = _wet2
        let dry = _dry
        let freeze = _freeze
        let inputGain: Float = freeze ? 0 : Self.fixedGain

        // Cache array counts before the hot loop — avoids repeated reads
        // of nonisolated(unsafe) array metadata on the RT thread.
        let combLCount = combsL.count
        let combRCount = combsR.count
        let apLCount = allpassesL.count
        let apRCount = allpassesR.count

        for frame in 0..<frameCount {
            let idxL = frame &* 2
            let idxR = frame &* 2 &+ 1

            let inputL = buffer[idxL]
            let inputR = buffer[idxR]
            let input = (inputL + inputR) * inputGain

            var outL: Float = 0
            var outR: Float = 0

            // Parallel comb filters
            for i in 0..<combLCount {
                outL += processComb(&combsL[i], input: input)
            }
            for i in 0..<combRCount {
                outR += processComb(&combsR[i], input: input)
            }

            // Series allpass filters
            for i in 0..<apLCount {
                outL = processAllpass(&allpassesL[i], input: outL)
            }
            for i in 0..<apRCount {
                outR = processAllpass(&allpassesR[i], input: outR)
            }

            // Mix: dry signal + wet reverb with stereo width
            buffer[idxL] = dry * inputL + wet1 * outL + wet2 * outR
            buffer[idxR] = dry * inputR + wet1 * outR + wet2 * outL
        }
    }

    // MARK: - Sample Rate

    func updateSampleRate(_ newRate: Double) {
        guard newRate != sampleRate else { return }
        let oldCombsL = combsL
        let oldCombsR = combsR
        let oldAllpassesL = allpassesL
        let oldAllpassesR = allpassesR

        sampleRate = newRate
        buildFilters(sampleRate: newRate)

        // Re-apply current settings to new filters
        if let settings = currentSettings {
            updateSettings(settings)
        }

        // Deferred cleanup of old delay lines
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.5) {
            for var comb in oldCombsL { comb.destroy() }
            for var comb in oldCombsR { comb.destroy() }
            for var ap in oldAllpassesL { ap.destroy() }
            for var ap in oldAllpassesR { ap.destroy() }
        }
    }

    // MARK: - Filter Construction

    private func buildFilters(sampleRate: Double) {
        let scale = Float(sampleRate) / 44100.0

        combsL = Self.combTuningsBase.map { base in
            CombFilter(size: max(1, Int(Float(base) * scale)))
        }
        combsR = Self.combTuningsBase.map { base in
            CombFilter(size: max(1, Int(Float(base + Self.stereoSpread) * scale)))
        }
        allpassesL = Self.allpassTuningsBase.map { base in
            AllpassFilter(size: max(1, Int(Float(base) * scale)), feedback: 0.5)
        }
        allpassesR = Self.allpassTuningsBase.map { base in
            AllpassFilter(size: max(1, Int(Float(base + Self.stereoSpread) * scale)), feedback: 0.5)
        }
    }

    private func destroyFilters() {
        for var comb in combsL { comb.destroy() }
        for var comb in combsR { comb.destroy() }
        for var ap in allpassesL { ap.destroy() }
        for var ap in allpassesR { ap.destroy() }
    }

    // MARK: - Inline Filter Processing

    @inline(__always)
    private func processComb(_ comb: inout CombFilter, input: Float) -> Float {
        let output = comb.buffer[comb.index]

        // One-pole lowpass damping
        comb.filterStore = output * comb.damp1 + comb.filterStore * comb.damp2

        // Write new sample: input + filtered feedback
        comb.buffer[comb.index] = input + comb.filterStore * comb.feedback

        // Advance write pointer
        comb.index += 1
        if comb.index >= comb.size {
            comb.index = 0
        }

        return output
    }

    @inline(__always)
    private func processAllpass(_ allpass: inout AllpassFilter, input: Float) -> Float {
        let buffered = allpass.buffer[allpass.index]
        let output = buffered - input

        allpass.buffer[allpass.index] = input + buffered * allpass.feedback

        allpass.index += 1
        if allpass.index >= allpass.size {
            allpass.index = 0
        }

        return output
    }
}

// MARK: - Delay-Based Filter Structures

/// Comb filter with one-pole lowpass damping in feedback path.
/// Uses raw pointer for RT-safe, contiguous memory access.
private struct CombFilter {
    var buffer: UnsafeMutablePointer<Float>
    var size: Int
    var index: Int = 0
    var filterStore: Float = 0
    var feedback: Float = 0
    var damp1: Float = 1.0  // 1 - damping
    var damp2: Float = 0.0  // damping

    init(size: Int) {
        self.size = size
        self.buffer = .allocate(capacity: size)
        self.buffer.initialize(repeating: 0, count: size)
    }

    mutating func destroy() {
        buffer.deallocate()
    }
}

/// Allpass filter for diffusion. Standard Schroeder allpass.
private struct AllpassFilter {
    var buffer: UnsafeMutablePointer<Float>
    var size: Int
    var index: Int = 0
    var feedback: Float

    init(size: Int, feedback: Float = 0.5) {
        self.size = size
        self.feedback = feedback
        self.buffer = .allocate(capacity: size)
        self.buffer.initialize(repeating: 0, count: size)
    }

    mutating func destroy() {
        buffer.deallocate()
    }
}
