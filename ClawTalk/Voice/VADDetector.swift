//
//  VADDetector.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import Combine

class VADDetector {
    enum VADEvent {
        case speechStarted
        case speechEnded
        case silenceDetected
    }

    private let vadEventSubject = PassthroughSubject<VADEvent, Never>()
    var vadEventPublisher: AnyPublisher<VADEvent, Never> {
        vadEventSubject.eraseToAnyPublisher()
    }

    var sensitivity: Float = 0.5
    var silenceTimeoutMs: Int = 1500

    private var isActive = false
    private var isSpeechActive = false
    private var silenceTimer: Timer?
    private var energyBuffer: [Float] = []
    private let bufferSize = 10

    // Simple energy-based VAD
    private let minEnergy: Float = 0.01
    private let speechThreshold: Float = 0.05

    func start() {
        isActive = true
        isSpeechActive = false
        energyBuffer.removeAll()
        silenceTimer?.invalidate()
        silenceTimer = nil
    }

    func stop() {
        isActive = false
        isSpeechActive = false
        silenceTimer?.invalidate()
        silenceTimer = nil
    }

    func processAudio(_ data: Data) {
        guard isActive else { return }

        // Calculate RMS energy
        let energy = calculateEnergy(data)

        // Add to buffer
        energyBuffer.append(energy)
        if energyBuffer.count > bufferSize {
            energyBuffer.removeFirst()
        }

        // Calculate average energy
        let avgEnergy = energyBuffer.reduce(0, +) / Float(energyBuffer.count)

        // Adjust threshold based on sensitivity
        let threshold = speechThreshold * (1.0 - sensitivity)

        if avgEnergy > threshold {
            handleSpeech()
        } else if avgEnergy < minEnergy {
            handleSilence()
        }
    }

    private func calculateEnergy(_ data: Data) -> Float {
        let samples = data.toPCM16()
        guard !samples.isEmpty else { return 0 }

        // Calculate RMS
        var sum: Float = 0
        for sample in samples {
            let normalized = Float(sample) / Float(Int16.max)
            sum += normalized * normalized
        }

        let rms = sqrt(sum / Float(samples.count))
        return rms
    }

    private func handleSpeech() {
        // Cancel silence timer
        silenceTimer?.invalidate()
        silenceTimer = nil

        if !isSpeechActive {
            isSpeechActive = true
            vadEventSubject.send(.speechStarted)
        }
    }

    private func handleSilence() {
        guard isSpeechActive else { return }

        // Start silence timer if not already running
        if silenceTimer == nil {
            let timeout = TimeInterval(silenceTimeoutMs) / 1000.0
            silenceTimer = Timer.scheduledTimer(withTimeInterval: timeout, repeats: false) { [weak self] _ in
                self?.onSilenceTimeout()
            }
        }
    }

    private func onSilenceTimeout() {
        if isSpeechActive {
            isSpeechActive = false
            vadEventSubject.send(.speechEnded)
            vadEventSubject.send(.silenceDetected)
        }

        silenceTimer = nil
    }
}
