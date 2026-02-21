//
//  AudioSessionManager.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import AVFoundation

class AudioSessionManager {
    private let audioSession = AVAudioSession.sharedInstance()

    func configure() {
        do {
            // Configure for voice chat with background audio support
            try audioSession.setCategory(
                .playAndRecord,
                mode: .voiceChat,
                options: [
                    .allowBluetooth,
                    .allowBluetoothA2DP,
                    .defaultToSpeaker,
                    .mixWithOthers
                ]
            )

            // Set preferred I/O buffer duration for low latency
            try audioSession.setPreferredIOBufferDuration(0.005) // 5ms

            // Set preferred sample rate
            try audioSession.setPreferredSampleRate(16000)

            print("Audio session configured")
        } catch {
            print("Failed to configure audio session: \(error.localizedDescription)")
        }
    }

    func activate() throws {
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        print("Audio session activated")
    }

    func deactivate() async {
        do {
            try audioSession.setActive(false, options: .notifyOthersOnDeactivation)
            print("Audio session deactivated")
        } catch {
            print("Failed to deactivate audio session: \(error.localizedDescription)")
        }
    }

    func isHeadphonesConnected() -> Bool {
        let outputs = audioSession.currentRoute.outputs
        return outputs.contains { output in
            output.portType == .bluetoothA2DP ||
            output.portType == .bluetoothHFP ||
            output.portType == .bluetoothLE ||
            output.portType == .headphones
        }
    }

    func getCurrentRoute() -> String {
        let route = audioSession.currentRoute
        let outputs = route.outputs.map { $0.portName }.joined(separator: ", ")
        let inputs = route.inputs.map { $0.portName }.joined(separator: ", ")
        return "Output: \(outputs), Input: \(inputs)"
    }
}
