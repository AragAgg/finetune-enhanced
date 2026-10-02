// FineTuneTests/SpatialProcessorTests.swift
import Testing
@testable import FineTune

@Suite("SpatialProcessor")
struct SpatialProcessorTests {

    @Test("Passthrough when disabled — output equals input")
    func passthroughWhenDisabled() {
        let processor = SpatialProcessor(sampleRate: 44100)
        var buffer: [Float] = [1.0, -1.0, 0.5, -0.5]
        let expected = buffer
        processor.process(buffer: &buffer, frameCount: 2)
        for i in 0..<buffer.count {
            #expect(abs(buffer[i] - expected[i]) < 1e-6)
        }
    }

    @Test("Width=0 (mono) — L and R become identical")
    func monoWidth() {
        let processor = SpatialProcessor(sampleRate: 44100)
        var settings = SpatialSettings.default
        settings.isEnabled = true
        settings.width = 0  // Mono
        settings.crossfeedAmount = 0
        processor.updateSettings(settings)

        var buffer: [Float] = [0.8, -0.2]  // L=0.8, R=-0.2
        processor.process(buffer: &buffer, frameCount: 1)

        // Mono: both channels = mid = (0.8 + -0.2) / 2 = 0.3
        #expect(abs(buffer[0] - 0.3) < 1e-5)
        #expect(abs(buffer[1] - 0.3) < 1e-5)
    }

    @Test("Width=100% — output approximately equals input")
    func normalWidth() {
        let processor = SpatialProcessor(sampleRate: 44100)
        var settings = SpatialSettings.default
        settings.isEnabled = true
        settings.width = 100  // Normal
        settings.crossfeedAmount = 0
        processor.updateSettings(settings)

        var buffer: [Float] = [0.8, -0.3]
        let original = buffer
        processor.process(buffer: &buffer, frameCount: 1)

        #expect(abs(buffer[0] - original[0]) < 1e-5)
        #expect(abs(buffer[1] - original[1]) < 1e-5)
    }

    @Test("Width=200% (extra wide) — stereo difference doubles")
    func extraWideWidth() {
        let processor = SpatialProcessor(sampleRate: 44100)
        var settings = SpatialSettings.default
        settings.isEnabled = true
        settings.width = 200  // Extra wide
        settings.crossfeedAmount = 0
        processor.updateSettings(settings)

        var buffer: [Float] = [0.8, 0.2]
        processor.process(buffer: &buffer, frameCount: 1)

        // mid = 0.5, side = 0.3, width factor = 2.0
        // L = mid + side * 2.0 = 0.5 + 0.6 = 1.1
        // R = mid - side * 2.0 = 0.5 - 0.6 = -0.1
        #expect(abs(buffer[0] - 1.1) < 1e-5)
        #expect(abs(buffer[1] - (-0.1)) < 1e-5)
    }

    @Test("Crossfeed mixes opposite channels")
    func crossfeedMixesChannels() {
        let processor = SpatialProcessor(sampleRate: 44100)
        var settings = SpatialSettings.default
        settings.isEnabled = true
        settings.width = 100
        settings.crossfeedAmount = 1.0
        processor.updateSettings(settings)

        // Process enough frames to fill the delay buffer
        var buffer = [Float](repeating: 0, count: 256)
        // Set L=1, R=0 for all frames
        for i in stride(from: 0, to: 256, by: 2) {
            buffer[i] = 1.0
            buffer[i + 1] = 0.0
        }
        processor.process(buffer: &buffer, frameCount: 128)

        // After enough frames, the right channel should have some energy
        // from the crossfeed of the left channel
        let lastR = buffer[255]  // Last R sample
        #expect(abs(lastR) > 0.01, "Crossfeed should mix left channel into right")
    }

    @Test("Sample rate change does not crash")
    func sampleRateChange() {
        let processor = SpatialProcessor(sampleRate: 44100)
        var settings = SpatialSettings.default
        settings.isEnabled = true
        processor.updateSettings(settings)

        processor.updateSampleRate(48000)
        processor.updateSampleRate(96000)
        processor.updateSampleRate(44100)

        var buffer = [Float](repeating: 0.1, count: 128)
        processor.process(buffer: &buffer, frameCount: 64)
    }
}
