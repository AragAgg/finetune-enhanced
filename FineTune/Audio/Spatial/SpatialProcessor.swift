// FineTune/Audio/Spatial/SpatialProcessor.swift
import Foundation

/// Stereo spatial audio processor with mid-side width control and Bauer-style crossfeed.
/// All processing is RT-safe: no allocations, locks, or logging in `process()`.
///
/// - Width: Mid-side encoding scales the side (L-R) signal. 0% = mono, 100% = normal, 200% = extra wide.
/// - Crossfeed: Simulates speaker listening on headphones by mixing a delayed, lowpass-filtered
///   opposite channel into each ear (interaural time delay + head shadow).
final class SpatialProcessor: @unchecked Sendable {

    // MARK: - RT-Safe State

    nonisolated(unsafe) private var _isEnabled: Bool = false
    nonisolated(unsafe) private var _width: Float = 1.0          // 0.0 - 2.0 (mapped from 0-200%)
    nonisolated(unsafe) private var _crossfeedAmount: Float = 0.0 // 0.0 - 1.0
    nonisolated(unsafe) private var _crossfeedDelaySamples: Int = 13
    nonisolated(unsafe) private var _lpCoeff: Float = 0.3

    // Crossfeed delay buffers (pre-allocated ring buffers)
    nonisolated(unsafe) private var delayBufferL: UnsafeMutablePointer<Float>
    nonisolated(unsafe) private var delayBufferR: UnsafeMutablePointer<Float>
    nonisolated(unsafe) private var delayWriteIndex: Int = 0

    // One-pole lowpass state for head shadow simulation
    nonisolated(unsafe) private var lpStateL: Float = 0
    nonisolated(unsafe) private var lpStateR: Float = 0

    private var sampleRate: Double
    private static let maxDelaySamples: Int = 64

    // Current settings for secondary tap cloning
    private(set) var currentSettings: SpatialSettings?

    var isEnabled: Bool { _isEnabled }

    // MARK: - Init

    init(sampleRate: Double) {
        self.sampleRate = sampleRate
        delayBufferL = .allocate(capacity: Self.maxDelaySamples)
        delayBufferL.initialize(repeating: 0, count: Self.maxDelaySamples)
        delayBufferR = .allocate(capacity: Self.maxDelaySamples)
        delayBufferR.initialize(repeating: 0, count: Self.maxDelaySamples)
        computeDerivedParams(sampleRate: sampleRate)
    }

    deinit {
        delayBufferL.deallocate()
        delayBufferR.deallocate()
    }

    // MARK: - Settings (main thread only)

    func updateSettings(_ settings: SpatialSettings) {
        currentSettings = settings
        _isEnabled = settings.isEnabled

        guard settings.isEnabled else { return }

        _width = settings.width / 100.0  // Convert 0-200 range to 0.0-2.0
        _crossfeedAmount = settings.crossfeedAmount
        computeDerivedParams(sampleRate: sampleRate)
    }

    // MARK: - RT-Safe Audio Processing

    /// Process stereo interleaved Float32 buffer in-place.
    /// Called from CoreAudio HAL I/O thread — MUST be RT-safe.
    func process(buffer: UnsafeMutablePointer<Float>, frameCount: Int) {
        guard _isEnabled, frameCount > 0 else { return }

        let w = _width
        let cf = _crossfeedAmount
        let delaySamples = _crossfeedDelaySamples
        let lpCoeff = _lpCoeff
        let maxDelay = Self.maxDelaySamples

        for frame in 0..<frameCount {
            let idxL = frame &* 2
            let idxR = frame &* 2 &+ 1
            var L = buffer[idxL]
            var R = buffer[idxR]

            // Step 1: Mid-Side stereo width
            let mid = (L + R) * 0.5
            let side = (L - R) * 0.5
            L = mid + side * w
            R = mid - side * w

            // Step 2: Crossfeed (headphone spatialization)
            if cf > 0 {
                // Write current samples to delay ring buffer
                let writeIdx = delayWriteIndex % maxDelay
                delayBufferL[writeIdx] = L
                delayBufferR[writeIdx] = R

                // Read delayed opposite-channel samples (interaural time delay)
                let readIdx = (delayWriteIndex &- delaySamples &+ maxDelay) % maxDelay
                let delayedL = delayBufferL[readIdx]
                let delayedR = delayBufferR[readIdx]

                // One-pole lowpass: simulates head shadow (high frequencies attenuated)
                lpStateL += lpCoeff * (delayedR - lpStateL)
                lpStateR += lpCoeff * (delayedL - lpStateR)

                // Mix crossfeed into opposite channels
                let cfGain = cf * 0.3  // Scale to avoid excessive bleed
                L = L * (1.0 - cfGain) + lpStateL * cfGain
                R = R * (1.0 - cfGain) + lpStateR * cfGain

                delayWriteIndex &+= 1
                // Wrap to prevent overflow over very long sessions
                if delayWriteIndex >= maxDelay * 1000 {
                    delayWriteIndex = delayWriteIndex % maxDelay
                }
            }

            buffer[idxL] = L
            buffer[idxR] = R
        }
    }

    // MARK: - Sample Rate

    func updateSampleRate(_ newRate: Double) {
        guard newRate != sampleRate else { return }
        sampleRate = newRate
        computeDerivedParams(sampleRate: newRate)

        // Reset delay buffers and filter state
        memset(delayBufferL, 0, Self.maxDelaySamples * MemoryLayout<Float>.size)
        memset(delayBufferR, 0, Self.maxDelaySamples * MemoryLayout<Float>.size)
        delayWriteIndex = 0
        lpStateL = 0
        lpStateR = 0
    }

    // MARK: - Private

    private func computeDerivedParams(sampleRate: Double) {
        // Interaural time delay: ~0.3ms for sound traveling around the head
        _crossfeedDelaySamples = max(1, min(Int(0.0003 * sampleRate), Self.maxDelaySamples - 1))

        // One-pole lowpass coefficient for head shadow (~700 Hz cutoff)
        let fc: Double = 700.0
        let dt = 1.0 / sampleRate
        let rc = 1.0 / (2.0 * Double.pi * fc)
        _lpCoeff = Float(dt / (rc + dt))
    }
}
