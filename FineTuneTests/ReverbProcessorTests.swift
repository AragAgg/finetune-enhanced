// FineTuneTests/ReverbProcessorTests.swift
import Testing
@testable import FineTune

@Suite("ReverbProcessor")
struct ReverbProcessorTests {

    @Test("Passthrough when disabled — output equals input")
    func passthroughWhenDisabled() {
        let processor = ReverbProcessor(sampleRate: 44100)
        // Not enabled by default
        var buffer: [Float] = [1.0, -1.0, 0.5, -0.5]
        let expected = buffer
        processor.process(buffer: &buffer, frameCount: 2)
        for i in 0..<buffer.count {
            #expect(abs(buffer[i] - expected[i]) < 1e-6)
        }
    }

    @Test("Impulse response produces reverb tail")
    func impulseResponseHasTail() {
        let processor = ReverbProcessor(sampleRate: 44100)
        var settings = ReverbSettings.default
        settings.isEnabled = true
        settings.roomSize = 0.5
        settings.wetDryMix = 0.5
        settings.damping = 0.5
        processor.updateSettings(settings)

        // Feed impulse at frame 0
        var buffer = [Float](repeating: 0, count: 2048)
        buffer[0] = 1.0  // L
        buffer[1] = 1.0  // R
        processor.process(buffer: &buffer, frameCount: 1024)

        // Check tail has energy beyond the first few samples
        var tailEnergy: Float = 0
        for i in 100..<1024 {
            tailEnergy += buffer[i * 2] * buffer[i * 2] + buffer[i * 2 + 1] * buffer[i * 2 + 1]
        }
        #expect(tailEnergy > 0.001, "Reverb should produce a tail after the impulse")
    }

    @Test("Freeze mode sustains reverb indefinitely")
    func freezeModeSustains() {
        let processor = ReverbProcessor(sampleRate: 44100)
        var settings = ReverbSettings.default
        settings.isEnabled = true
        settings.wetDryMix = 1.0
        settings.roomSize = 0.8
        settings.freeze = false
        processor.updateSettings(settings)

        // Feed some signal
        var buffer = [Float](repeating: 0.5, count: 512)
        processor.process(buffer: &buffer, frameCount: 256)

        // Now enable freeze
        settings.freeze = true
        processor.updateSettings(settings)

        // Process silence — freeze should sustain the reverb tail
        var silenceBuffer = [Float](repeating: 0, count: 1024)
        processor.process(buffer: &silenceBuffer, frameCount: 512)

        var energy: Float = 0
        for sample in silenceBuffer {
            energy += sample * sample
        }
        #expect(energy > 0.01, "Freeze mode should sustain reverb when input is silent")
    }

    @Test("Sample rate change does not crash")
    func sampleRateChange() {
        let processor = ReverbProcessor(sampleRate: 44100)
        var settings = ReverbSettings.default
        settings.isEnabled = true
        processor.updateSettings(settings)

        processor.updateSampleRate(48000)
        processor.updateSampleRate(96000)
        processor.updateSampleRate(44100)

        var buffer = [Float](repeating: 0.1, count: 256)
        processor.process(buffer: &buffer, frameCount: 128)
        // No crash = pass
    }

    @Test("Preset settings produce different outputs")
    func presetsProduceDifferentResults() {
        let smallRoom = ReverbProcessor(sampleRate: 44100)
        smallRoom.updateSettings(ReverbPreset.smallRoom.settings)

        let cathedral = ReverbProcessor(sampleRate: 44100)
        cathedral.updateSettings(ReverbPreset.cathedral.settings)

        // Same impulse
        var bufSmall = [Float](repeating: 0, count: 512)
        bufSmall[0] = 1.0; bufSmall[1] = 1.0
        var bufCathedral = [Float](repeating: 0, count: 512)
        bufCathedral[0] = 1.0; bufCathedral[1] = 1.0

        smallRoom.process(buffer: &bufSmall, frameCount: 256)
        cathedral.process(buffer: &bufCathedral, frameCount: 256)

        // The outputs should differ
        var diff: Float = 0
        for i in 0..<512 {
            diff += abs(bufSmall[i] - bufCathedral[i])
        }
        #expect(diff > 0.01, "Different presets should produce different outputs")
    }
}
