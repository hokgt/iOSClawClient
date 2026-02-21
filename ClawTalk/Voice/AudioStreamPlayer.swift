//
//  AudioStreamPlayer.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import AVFoundation

actor AudioStreamPlayer {
    private var audioEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var isPlaying = false

    // Audio format: matches the format received from server
    private let sampleRate: Double = 24000
    private let channelCount: AVAudioChannelCount = 1

    func play(data: Data) async throws {
        stop()

        audioEngine = AVAudioEngine()
        guard let audioEngine = audioEngine else {
            throw AudioPlayerError.engineInitFailed
        }

        playerNode = AVAudioPlayerNode()
        guard let playerNode = playerNode else {
            throw AudioPlayerError.nodeInitFailed
        }

        audioEngine.attach(playerNode)

        // Create audio format
        guard let format = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: sampleRate,
            channels: channelCount,
            interleaved: true
        ) else {
            throw AudioPlayerError.formatCreationFailed
        }

        // Connect player node to output
        audioEngine.connect(playerNode, to: audioEngine.mainMixerNode, format: format)

        // Create audio buffer
        let frameCount = AVAudioFrameCount(data.count / MemoryLayout<Int16>.size)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            throw AudioPlayerError.bufferCreationFailed
        }

        buffer.frameLength = frameCount

        // Copy data to buffer
        guard let channelData = buffer.int16ChannelData else {
            throw AudioPlayerError.bufferCreationFailed
        }

        data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            guard let baseAddress = bytes.baseAddress else { return }
            channelData[0].initialize(from: baseAddress.assumingMemoryBound(to: Int16.self), count: Int(frameCount))
        }

        // Start engine
        audioEngine.prepare()
        try audioEngine.start()

        // Schedule and play buffer
        playerNode.scheduleBuffer(buffer) {
            Task {
                await self.handlePlaybackComplete()
            }
        }

        playerNode.play()
        isPlaying = true

        // Wait for playback to complete
        while isPlaying {
            try await Task.sleep(nanoseconds: 100_000_000) // 100ms
        }
    }

    func stop() {
        playerNode?.stop()
        audioEngine?.stop()

        if let playerNode = playerNode, let audioEngine = audioEngine {
            audioEngine.detach(playerNode)
        }

        playerNode = nil
        audioEngine = nil
        isPlaying = false
    }

    private func handlePlaybackComplete() {
        isPlaying = false
    }

    enum AudioPlayerError: Error {
        case engineInitFailed
        case nodeInitFailed
        case formatCreationFailed
        case bufferCreationFailed
    }
}
