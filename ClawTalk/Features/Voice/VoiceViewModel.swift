//
//  VoiceViewModel.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import Combine

@MainActor
class VoiceViewModel: ObservableObject {
    private var voiceEngine: VoiceEngine?
    private var connectionManager: ConnectionManager?
    private var cancellables = Set<AnyCancellable>()

    func setup(voiceEngine: VoiceEngine, connectionManager: ConnectionManager) {
        self.voiceEngine = voiceEngine
        self.connectionManager = connectionManager

        setupBindings()
    }

    func cleanup() {
        cancellables.removeAll()

        Task {
            if voiceEngine?.voiceState == .listening {
                await voiceEngine?.stopListening()
            }

            try? await connectionManager?.stopVoice()
        }
    }

    private func setupBindings() {
        guard let connectionManager = connectionManager else { return }

        // Handle incoming server messages
        connectionManager.messagePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                self?.handleServerMessage(message)
            }
            .store(in: &cancellables)

        // Forward audio chunks to server
        guard let voiceEngine = voiceEngine else { return }

        // Note: In a real implementation, we'd need to access the audio capture's
        // publisher directly and forward chunks to the connection manager
    }

    private func handleServerMessage(_ message: ServerMessage) {
        switch message {
        case .transcript(let text, let isFinal):
            voiceEngine?.updateTranscript(text, isFinal: isFinal)

        case .audioChunk(let data):
            Task {
                try? await voiceEngine?.playAudio(data: data)
            }

        case .voiceStopped:
            voiceEngine?.voiceState = .idle

        case .error(_, let errorMsg):
            voiceEngine?.voiceState = .error(errorMsg)

        default:
            break
        }
    }
}
