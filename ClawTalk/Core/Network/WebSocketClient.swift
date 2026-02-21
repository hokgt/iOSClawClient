//
//  WebSocketClient.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import Combine

@MainActor
class WebSocketClient: NSObject, ObservableObject {
    @Published var connectionState: ConnectionState = .disconnected
    @Published var lastError: Error?

    enum ConnectionState {
        case disconnected
        case connecting
        case connected
        case reconnecting
    }

    private var webSocketTask: URLSessionWebSocketTask?
    private var urlSession: URLSession?
    private var serverURL: URL?
    private var apiKey: String?

    private var messageSubject = PassthroughSubject<ServerMessage, Never>()
    var messagePublisher: AnyPublisher<ServerMessage, Never> {
        messageSubject.eraseToAnyPublisher()
    }

    private var reconnectTimer: Timer?
    private var pingTimer: Timer?
    private var reconnectAttempts = 0
    private let maxReconnectAttempts = 5

    override init() {
        super.init()
        let config = URLSessionConfiguration.default
        config.waitsForConnectivity = true
        urlSession = URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }

    func connect(url: URL, apiKey: String) {
        self.serverURL = url
        self.apiKey = apiKey

        guard connectionState == .disconnected else { return }

        connectionState = .connecting
        reconnectAttempts = 0

        performConnection()
    }

    private func performConnection() {
        guard let serverURL = serverURL else { return }

        webSocketTask = urlSession?.webSocketTask(with: serverURL)
        webSocketTask?.resume()

        receiveMessage()
        startPingTimer()

        // Authenticate immediately after connection
        if let apiKey = apiKey {
            Task {
                try? await send(message: .authenticate(apiKey: apiKey))
            }
        }
    }

    func disconnect() {
        stopTimers()
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
        connectionState = .disconnected
        reconnectAttempts = 0
    }

    func send(message: ClientMessage) async throws {
        guard connectionState == .connected else {
            throw WebSocketError.notConnected
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(message)

        let message = URLSessionWebSocketTask.Message.data(data)
        try await webSocketTask?.send(message)
    }

    func sendBinary(data: Data) async throws {
        guard connectionState == .connected else {
            throw WebSocketError.notConnected
        }

        let message = URLSessionWebSocketTask.Message.data(data)
        try await webSocketTask?.send(message)
    }

    private func receiveMessage() {
        webSocketTask?.receive { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let message):
                Task { @MainActor in
                    self.handleMessage(message)
                    self.receiveMessage()
                }

            case .failure(let error):
                Task { @MainActor in
                    self.handleError(error)
                }
            }
        }
    }

    private func handleMessage(_ message: URLSessionWebSocketTask.Message) {
        switch message {
        case .data(let data):
            // Handle binary audio data
            messageSubject.send(.audioChunk(data: data))

        case .string(let text):
            guard let data = text.data(using: .utf8) else { return }

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601

            do {
                let serverMessage = try decoder.decode(ServerMessage.self, from: data)
                handleServerMessage(serverMessage)
            } catch {
                print("Failed to decode server message: \(error)")
            }

        @unknown default:
            break
        }
    }

    private func handleServerMessage(_ message: ServerMessage) {
        switch message {
        case .authenticated:
            connectionState = .connected
            reconnectAttempts = 0

        case .error(let code, let errorMessage):
            print("Server error [\(code)]: \(errorMessage)")

        default:
            break
        }

        messageSubject.send(message)
    }

    private func handleError(_ error: Error) {
        lastError = error
        print("WebSocket error: \(error.localizedDescription)")

        if connectionState == .connected {
            connectionState = .disconnected
            attemptReconnect()
        }
    }

    private func attemptReconnect() {
        guard reconnectAttempts < maxReconnectAttempts else {
            connectionState = .disconnected
            return
        }

        reconnectAttempts += 1
        connectionState = .reconnecting

        let delay = min(pow(2.0, Double(reconnectAttempts)), 30.0)
        reconnectTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.performConnection()
            }
        }
    }

    private func startPingTimer() {
        pingTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                try? await self?.send(message: .ping)
            }
        }
    }

    private func stopTimers() {
        reconnectTimer?.invalidate()
        reconnectTimer = nil
        pingTimer?.invalidate()
        pingTimer = nil
    }

    enum WebSocketError: Error {
        case notConnected
        case encodingFailed
        case decodingFailed
    }
}

// MARK: - URLSessionWebSocketDelegate

extension WebSocketClient: URLSessionWebSocketDelegate {
    nonisolated func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didOpenWithProtocol protocol: String?
    ) {
        Task { @MainActor in
            print("WebSocket connected")
        }
    }

    nonisolated func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        Task { @MainActor in
            self.connectionState = .disconnected
            print("WebSocket disconnected: \(closeCode)")
            self.attemptReconnect()
        }
    }
}
