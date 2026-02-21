//
//  DataStore.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import SwiftData

@MainActor
class DataStore: ObservableObject {
    static let shared = DataStore()

    private var modelContainer: ModelContainer?
    private var modelContext: ModelContext?

    private init() {
        setupContainer()
    }

    private func setupContainer() {
        let schema = Schema([
            StoredMessage.self,
            StoredAgent.self,
            StoredSession.self
        ])

        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            modelContainer = try ModelContainer(for: schema, configurations: [configuration])
            modelContext = modelContainer?.mainContext
        } catch {
            print("Failed to create model container: \(error)")
        }
    }

    func getContext() -> ModelContext? {
        return modelContext
    }

    // MARK: - Message Operations

    func saveMessage(_ message: Message) throws {
        guard let context = modelContext else { return }

        let stored = StoredMessage.from(message)
        context.insert(stored)

        try context.save()
    }

    func fetchMessages(sessionId: String) throws -> [Message] {
        guard let context = modelContext else { return [] }

        let descriptor = FetchDescriptor<StoredMessage>(
            predicate: #Predicate { $0.sessionId == sessionId },
            sortBy: [SortDescriptor(\.timestamp, order: .forward)]
        )

        let storedMessages = try context.fetch(descriptor)
        return storedMessages.map { $0.toMessage() }
    }

    func fetchAllMessages() throws -> [Message] {
        guard let context = modelContext else { return [] }

        let descriptor = FetchDescriptor<StoredMessage>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )

        let storedMessages = try context.fetch(descriptor)
        return storedMessages.map { $0.toMessage() }
    }

    func deleteMessage(id: String) throws {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<StoredMessage>(
            predicate: #Predicate { $0.id == id }
        )

        if let message = try context.fetch(descriptor).first {
            context.delete(message)
            try context.save()
        }
    }

    // MARK: - Agent Operations

    func saveAgent(_ agent: Agent) throws {
        guard let context = modelContext else { return }

        let stored = StoredAgent.from(agent)
        context.insert(stored)

        try context.save()
    }

    func fetchAgents() throws -> [Agent] {
        guard let context = modelContext else { return [] }

        let descriptor = FetchDescriptor<StoredAgent>(
            sortBy: [SortDescriptor(\.name, order: .forward)]
        )

        let storedAgents = try context.fetch(descriptor)
        return storedAgents.map { $0.toAgent() }
    }

    func updateAgent(_ agent: Agent) throws {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<StoredAgent>(
            predicate: #Predicate { $0.id == agent.id }
        )

        if let stored = try context.fetch(descriptor).first {
            stored.name = agent.name
            stored.agentDescription = agent.description
            stored.avatarUrl = agent.avatarUrl
            stored.capabilities = agent.capabilities
            stored.isOnline = agent.isOnline
            stored.lastActive = Date()

            try context.save()
        }
    }

    // MARK: - Session Operations

    func createSession(agentId: String?) throws -> String {
        guard let context = modelContext else { return UUID().uuidString }

        let sessionId = UUID().uuidString
        let session = StoredSession(
            id: sessionId,
            agentId: agentId,
            startTime: Date()
        )

        context.insert(session)
        try context.save()

        return sessionId
    }

    func endSession(id: String) throws {
        guard let context = modelContext else { return }

        let descriptor = FetchDescriptor<StoredSession>(
            predicate: #Predicate { $0.id == id }
        )

        if let session = try context.fetch(descriptor).first {
            session.endTime = Date()
            try context.save()
        }
    }

    func fetchSessions() throws -> [StoredSession] {
        guard let context = modelContext else { return [] }

        let descriptor = FetchDescriptor<StoredSession>(
            sortBy: [SortDescriptor(\.startTime, order: .reverse)]
        )

        return try context.fetch(descriptor)
    }

    // MARK: - Cleanup

    func clearAllData() throws {
        guard let context = modelContext else { return }

        try context.delete(model: StoredMessage.self)
        try context.delete(model: StoredAgent.self)
        try context.delete(model: StoredSession.self)

        try context.save()
    }
}
