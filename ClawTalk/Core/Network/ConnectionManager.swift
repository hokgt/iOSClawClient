//
//  ConnectionManager.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import Combine

@MainActor
class ConnectionManager: ObservableObject {
    @Published var isConnected = false
    @Published var currentAgent: Agent?
    @Published var sessionId: String?

    private let webSocketClient = WebSocketClient()
    private var cancellables = Set<AnyCancellable>()
    private var config: Configuration?

    var messagePublisher: AnyPublisher<ServerMessage, Never> {
        webSocketClient.messagePublisher
    }

    init() {
        setupBindings()
    }

    func configure(with config: Configuration) {
        self.config = config

        if !config.gateway.apiKey.isEmpty {
            connect()
        }
    }

    func connect() {
        guard let config = config,
              let url = URL(string: config.gateway.url) else {
            return
        }

        webSocketClient.connect(url: url, apiKey: config.gateway.apiKey)
    }

    func disconnect() {
        webSocketClient.disconnect()
    }

    func sendMessage(text: String, agentId: String? = nil) async throws {
        try await webSocketClient.send(message: .sendMessage(text: text, agentId: agentId))
    }

    func startVoice(agentId: String? = nil) async throws {
        try await webSocketClient.send(message: .startVoice(agentId: agentId))
    }

    func sendAudioChunk(data: Data) async throws {
        try await webSocketClient.send(message: .audioChunk(data: data))
    }

    func stopVoice() async throws {
        try await webSocketClient.send(message: .stopVoice)
    }

    private func setupBindings() {
        webSocketClient.$connectionState
            .map { $0 == .connected }
            .assign(to: &$isConnected)

        webSocketClient.messagePublisher
            .sink { [weak self] message in
                self?.handleServerMessage(message)
            }
            .store(in: &cancellables)
    }

    private func handleServerMessage(_ message: ServerMessage) {
        switch message {
        case .authenticated(let sessionId):
            self.sessionId = sessionId
            print("Authenticated with session ID: \(sessionId)")

        case .voiceStarted(let sessionId):
            print("Voice session started: \(sessionId)")

        case .voiceStopped:
            print("Voice session stopped")

        case .error(let code, let message):
            print("Server error [\(code)]: \(message)")

        default:
            break
        }
    }
}

// MARK: - Agent Model

struct Agent: Identifiable, Codable {
    let id: String
    let name: String
    let description: String?
    let avatarUrl: String?
    let capabilities: [String]
    let isOnline: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case description
        case avatarUrl = "avatar_url"
        case capabilities
        case isOnline = "is_online"
    }
}
