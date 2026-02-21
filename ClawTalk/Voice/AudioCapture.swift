//
//  AudioCapture.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import AVFoundation
import Combine

class AudioCapture: NSObject {
    private var audioEngine: AVAudioEngine?
    private var inputNode: AVAudioInputNode?

    private let audioDataSubject = PassthroughSubject<Data, Never>()
    var audioDataPublisher: AnyPublisher<Data, Never> {
        audioDataSubject.eraseToAnyPublisher()
    }

    // Audio format: 16kHz, mono, PCM16
    private let sampleRate: Double = 16000
    private let channelCount: AVAudioChannelCount = 1
    private let bitDepth = 16

    override init() {
        super.init()
    }

    func start() throws {
        stop() // Ensure clean state

        audioEngine = AVAudioEngine()
        guard let audioEngine = audioEngine else {
            throw AudioCaptureError.engineInitFailed
        }

        inputNode = audioEngine.inputNode

        guard let inputNode = inputNode else {
            throw AudioCaptureError.noInputNode
        }

        // Get the input format
        let inputFormat = inputNode.inputFormat(forBus: 0)

        // Create desired format (16kHz, mono, PCM16)
        guard let desiredFormat = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: sampleRate,
            channels: channelCount,
            interleaved: true
        ) else {
            throw AudioCaptureError.formatCreationFailed
        }

        // Install tap on input node
        let bufferSize: AVAudioFrameCount = 4096
        inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: inputFormat) { [weak self] buffer, _ in
            self?.processAudioBuffer(buffer, desiredFormat: desiredFormat)
        }

        // Start the audio engine
        audioEngine.prepare()
        try audioEngine.start()

        print("Audio capture started")
    }

    func stop() {
        inputNode?.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        inputNode = nil

        print("Audio capture stopped")
    }

    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer, desiredFormat: AVAudioFormat) {
        // Convert to desired format if needed
        guard let convertedBuffer = convertBuffer(buffer, to: desiredFormat) else {
            return
        }

        // Extract PCM data
        guard let channelData = convertedBuffer.int16ChannelData else {
            return
        }

        let frameLength = Int(convertedBuffer.frameLength)
        let data = Data(bytes: channelData[0], count: frameLength * MemoryLayout<Int16>.size)

        // Publish audio data
        audioDataSubject.send(data)
    }

    private func convertBuffer(_ buffer: AVAudioPCMBuffer, to format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let converter = AVAudioConverter(from: buffer.format, to: format) else {
            return nil
        }

        let capacity = AVAudioFrameCount(format.sampleRate) * buffer.frameLength / AVAudioFrameCount(buffer.format.sampleRate)

        guard let convertedBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else {
            return nil
        }

        var error: NSError?
        let inputBlock: AVAudioConverterInputBlock = { _, outStatus in
            outStatus.pointee = .haveData
            return buffer
        }

        converter.convert(to: convertedBuffer, error: &error, withInputFrom: inputBlock)

        if let error = error {
            print("Conversion error: \(error.localizedDescription)")
            return nil
        }

        return convertedBuffer
    }

    enum AudioCaptureError: Error {
        case engineInitFailed
        case noInputNode
        case formatCreationFailed
        case conversionFailed
    }
}
