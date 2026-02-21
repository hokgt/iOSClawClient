//
//  VoiceEngine.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import AVFoundation
import Combine

@MainActor
class VoiceEngine: NSObject, ObservableObject {
    @Published var voiceState: VoiceState = .idle
    @Published var currentTranscript: String = ""
    @Published var permissionGranted: Bool = false

    enum VoiceState {
        case idle
        case listening
        case processing
        case speaking
        case error(String)
    }

    private let audioCapture = AudioCapture()
    private let audioPlayer = AudioStreamPlayer()
    private let vadDetector = VADDetector()
    private let audioSessionManager = AudioSessionManager()
    private let headphoneHandler = HeadphoneHandler()

    private var config: Configuration?
    private var cancellables = Set<AnyCancellable>()

    override init() {
        super.init()
        setupBindings()
    }

    func configure(with config: Configuration) {
        self.config = config

        // Configure VAD sensitivity
        vadDetector.sensitivity = config.voice.vadSensitivity
        vadDetector.silenceTimeoutMs = config.voice.silenceTimeoutMs

        // Setup audio session
        audioSessionManager.configure()
    }

    func requestMicrophonePermission() {
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                self?.permissionGranted = granted
            }
        }
    }

    func startListening() async throws {
        guard permissionGranted else {
            voiceState = .error("Microphone permission not granted")
            return
        }

        voiceState = .listening
        currentTranscript = ""

        // Activate audio session
        try audioSessionManager.activate()

        // Start audio capture
        try audioCapture.start()

        // Start VAD
        vadDetector.start()

        // Provide haptic feedback
        if config?.ui.hapticFeedback == true {
            hapticFeedback()
        }
    }

    func stopListening() async {
        voiceState = .processing

        audioCapture.stop()
        vadDetector.stop()

        await audioSessionManager.deactivate()

        if config?.ui.hapticFeedback == true {
            hapticSuccess()
        }
    }

    func playAudio(data: Data) async throws {
        voiceState = .speaking

        try await audioPlayer.play(data: data)

        voiceState = .idle
    }

    func stopSpeaking() {
        audioPlayer.stop()
        voiceState = .idle
    }

    func updateTranscript(_ text: String, isFinal: Bool) {
        currentTranscript = text

        if isFinal {
            voiceState = .processing
        }
    }

    func handleError(_ error: Error) {
        voiceState = .error(error.localizedDescription)

        if config?.ui.hapticFeedback == true {
            hapticError()
        }
    }

    private func setupBindings() {
        // Forward audio chunks from capture
        audioCapture.audioDataPublisher
            .sink { [weak self] data in
                self?.vadDetector.processAudio(data)
            }
            .store(in: &cancellables)

        // Handle VAD events
        vadDetector.vadEventPublisher
            .sink { [weak self] event in
                self?.handleVADEvent(event)
            }
            .store(in: &cancellables)

        // Handle headphone button events
        headphoneHandler.buttonEventPublisher
            .sink { [weak self] event in
                Task { @MainActor in
                    await self?.handleHeadphoneEvent(event)
                }
            }
            .store(in: &cancellables)
    }

    private func handleVADEvent(_ event: VADDetector.VADEvent) {
        switch event {
        case .speechStarted:
            print("Speech started")

        case .speechEnded:
            print("Speech ended")
            Task {
                await stopListening()
            }

        case .silenceDetected:
            print("Silence detected")
        }
    }

    private func handleHeadphoneEvent(_ event: HeadphoneHandler.ButtonEvent) async {
        switch event {
        case .singlePress:
            if voiceState == .idle {
                try? await startListening()
            } else if voiceState == .listening {
                await stopListening()
            } else if voiceState == .speaking {
                stopSpeaking()
            }

        case .doublePress:
            stopSpeaking()
            voiceState = .idle

        case .longPress:
            try? await startListening()
        }
    }

    private func hapticFeedback() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }

    private func hapticSuccess() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    private func hapticError() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }
}
