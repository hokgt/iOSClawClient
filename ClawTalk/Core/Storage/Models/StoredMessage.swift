//
//  StoredMessage.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import SwiftData

@Model
class StoredMessage {
    @Attribute(.unique) var id: String
    var sessionId: String
    var sender: String
    var contentType: String
    var textContent: String?
    var transcription: String?
    var audioUrl: String?
    var toolName: String?
    var timestamp: Date
    var agentId: String?

    init(
        id: String,
        sessionId: String,
        sender: String,
        contentType: String,
        textContent: String? = nil,
        transcription: String? = nil,
        audioUrl: String? = nil,
        toolName: String? = nil,
        timestamp: Date,
        agentId: String? = nil
    ) {
        self.id = id
        self.sessionId = sessionId
        self.sender = sender
        self.contentType = contentType
        self.textContent = textContent
        self.transcription = transcription
        self.audioUrl = audioUrl
        self.toolName = toolName
        self.timestamp = timestamp
        self.agentId = agentId
    }

    static func from(_ message: Message) -> StoredMessage {
        var contentType = ""
        var textContent: String?
        var transcription: String?
        var audioUrl: String?
        var toolName: String?

        switch message.content {
        case .text(let text):
            contentType = "text"
            textContent = text

        case .voice(let trans, let url):
            contentType = "voice"
            transcription = trans
            audioUrl = url

        case .toolUse(let name, _):
            contentType = "tool_use"
            toolName = name

        case .toolResult(_, let output):
            contentType = "tool_result"
            textContent = output
        }

        return StoredMessage(
            id: message.id,
            sessionId: message.sessionId,
            sender: message.sender.rawValue,
            contentType: contentType,
            textContent: textContent,
            transcription: transcription,
            audioUrl: audioUrl,
            toolName: toolName,
            timestamp: message.timestamp,
            agentId: message.agentId
        )
    }

    func toMessage() -> Message {
        let sender = Message.Sender(rawValue: self.sender) ?? .system
        var content: Message.MessageContent

        switch contentType {
        case "text":
            content = .text(textContent ?? "")

        case "voice":
            content = .voice(transcription: transcription ?? "", audioUrl: audioUrl)

        case "tool_use":
            content = .toolUse(name: toolName ?? "", input: [:])

        case "tool_result":
            content = .toolResult(toolUseId: "", output: textContent ?? "")

        default:
            content = .text("")
        }

        return Message(
            id: id,
            sessionId: sessionId,
            sender: sender,
            content: content,
            timestamp: timestamp,
            agentId: agentId
        )
    }
}

@Model
class StoredAgent {
    @Attribute(.unique) var id: String
    var name: String
    var agentDescription: String?
    var avatarUrl: String?
    var capabilities: [String]
    var isOnline: Bool
    var lastActive: Date?

    init(
        id: String,
        name: String,
        agentDescription: String? = nil,
        avatarUrl: String? = nil,
        capabilities: [String] = [],
        isOnline: Bool = false,
        lastActive: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.agentDescription = agentDescription
        self.avatarUrl = avatarUrl
        self.capabilities = capabilities
        self.isOnline = isOnline
        self.lastActive = lastActive
    }

    static func from(_ agent: Agent) -> StoredAgent {
        StoredAgent(
            id: agent.id,
            name: agent.name,
            agentDescription: agent.description,
            avatarUrl: agent.avatarUrl,
            capabilities: agent.capabilities,
            isOnline: agent.isOnline,
            lastActive: Date()
        )
    }

    func toAgent() -> Agent {
        Agent(
            id: id,
            name: name,
            description: agentDescription,
            avatarUrl: avatarUrl,
            capabilities: capabilities,
            isOnline: isOnline
        )
    }
}

@Model
class StoredSession {
    @Attribute(.unique) var id: String
    var agentId: String?
    var startTime: Date
    var endTime: Date?
    var messageCount: Int

    init(id: String, agentId: String? = nil, startTime: Date, endTime: Date? = nil, messageCount: Int = 0) {
        self.id = id
        self.agentId = agentId
        self.startTime = startTime
        self.endTime = endTime
        self.messageCount = messageCount
    }
}
