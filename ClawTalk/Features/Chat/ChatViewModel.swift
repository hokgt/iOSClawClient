//
//  ChatViewModel.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import Combine

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var isAgentTyping = false
    @Published var errorMessage: String?

    private var connectionManager: ConnectionManager?
    private var cancellables = Set<AnyCancellable>()
    private let dataStore = DataStore.shared

    func setup(connectionManager: ConnectionManager) {
        self.connectionManager = connectionManager

        // Load messages from storage
        loadMessages()

        // Subscribe to incoming messages
        connectionManager.messagePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] serverMessage in
                self?.handleServerMessage(serverMessage)
            }
            .store(in: &cancellables)
    }

    func sendMessage(text: String) {
        guard let connectionManager = connectionManager else { return }

        // Create user message
        let message = Message(
            id: UUID().uuidString,
            sessionId: connectionManager.sessionId ?? "",
            sender: .user,
            content: .text(text),
            timestamp: Date(),
            agentId: connectionManager.currentAgent?.id
        )

        // Add to UI
        messages.append(message)

        // Save to storage
        try? dataStore.saveMessage(message)

        // Send via WebSocket
        Task {
            do {
                try await connectionManager.sendMessage(
                    text: text,
                    agentId: connectionManager.currentAgent?.id
                )
            } catch {
                self.errorMessage = "Failed to send message: \(error.localizedDescription)"
            }
        }
    }

    func clearMessages() {
        messages.removeAll()

        // Clear from storage
        Task {
            try? await dataStore.clearAllData()
        }
    }

    private func loadMessages() {
        Task {
            do {
                let loadedMessages = try dataStore.fetchAllMessages()
                self.messages = loadedMessages
            } catch {
                print("Failed to load messages: \(error)")
            }
        }
    }

    private func handleServerMessage(_ serverMessage: ServerMessage) {
        switch serverMessage {
        case .message(let message):
            messages.append(message)
            try? dataStore.saveMessage(message)
            isAgentTyping = false

        case .agentTyping:
            isAgentTyping = true

        case .transcript(let text, let isFinal):
            if isFinal {
                // Add user's voice message
                let message = Message(
                    id: UUID().uuidString,
                    sessionId: connectionManager?.sessionId ?? "",
                    sender: .user,
                    content: .voice(transcription: text, audioUrl: nil),
                    timestamp: Date(),
                    agentId: connectionManager?.currentAgent?.id
                )
                messages.append(message)
                try? dataStore.saveMessage(message)
            }

        case .error(let code, let errorMsg):
            errorMessage = "[\(code)] \(errorMsg)"

        default:
            break
        }
    }
}
