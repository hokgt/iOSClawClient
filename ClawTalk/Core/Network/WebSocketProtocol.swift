//
//  WebSocketProtocol.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation

// MARK: - Client to Server Messages

enum ClientMessage: Encodable {
    case authenticate(apiKey: String)
    case sendMessage(text: String, agentId: String?)
    case startVoice(agentId: String?)
    case audioChunk(data: Data)
    case stopVoice
    case ping

    private enum CodingKeys: String, CodingKey {
        case type
        case apiKey = "api_key"
        case text
        case agentId = "agent_id"
        case data
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case .authenticate(let apiKey):
            try container.encode("authenticate", forKey: .type)
            try container.encode(apiKey, forKey: .apiKey)

        case .sendMessage(let text, let agentId):
            try container.encode("send_message", forKey: .type)
            try container.encode(text, forKey: .text)
            if let agentId = agentId {
                try container.encode(agentId, forKey: .agentId)
            }

        case .startVoice(let agentId):
            try container.encode("start_voice", forKey: .type)
            if let agentId = agentId {
                try container.encode(agentId, forKey: .agentId)
            }

        case .audioChunk(let data):
            try container.encode("audio_chunk", forKey: .type)
            try container.encode(data.base64EncodedString(), forKey: .data)

        case .stopVoice:
            try container.encode("stop_voice", forKey: .type)

        case .ping:
            try container.encode("ping", forKey: .type)
        }
    }
}

// MARK: - Server to Client Messages

enum ServerMessage: Decodable {
    case authenticated(sessionId: String)
    case message(Message)
    case voiceStarted(sessionId: String)
    case transcript(text: String, isFinal: Bool)
    case audioChunk(data: Data)
    case voiceStopped
    case agentTyping(agentId: String)
    case error(code: String, message: String)
    case pong

    private enum CodingKeys: String, CodingKey {
        case type
        case sessionId = "session_id"
        case message
        case text
        case isFinal = "is_final"
        case data
        case agentId = "agent_id"
        case code
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        switch type {
        case "authenticated":
            let sessionId = try container.decode(String.self, forKey: .sessionId)
            self = .authenticated(sessionId: sessionId)

        case "message":
            let message = try container.decode(Message.self, forKey: .message)
            self = .message(message)

        case "voice_started":
            let sessionId = try container.decode(String.self, forKey: .sessionId)
            self = .voiceStarted(sessionId: sessionId)

        case "transcript":
            let text = try container.decode(String.self, forKey: .text)
            let isFinal = try container.decode(Bool.self, forKey: .isFinal)
            self = .transcript(text: text, isFinal: isFinal)

        case "audio_chunk":
            let dataString = try container.decode(String.self, forKey: .data)
            guard let data = Data(base64Encoded: dataString) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .data,
                    in: container,
                    debugDescription: "Invalid base64 data"
                )
            }
            self = .audioChunk(data: data)

        case "voice_stopped":
            self = .voiceStopped

        case "agent_typing":
            let agentId = try container.decode(String.self, forKey: .agentId)
            self = .agentTyping(agentId: agentId)

        case "error":
            let code = try container.decode(String.self, forKey: .code)
            let message = try container.decode(String.self, forKey: .message)
            self = .error(code: code, message: message)

        case "pong":
            self = .pong

        default:
            throw DecodingError.dataCorruptedError(
                forKey: .type,
                in: container,
                debugDescription: "Unknown message type: \(type)"
            )
        }
    }
}

// MARK: - Data Models

struct Message: Codable, Identifiable {
    let id: String
    let sessionId: String
    let sender: Sender
    let content: MessageContent
    let timestamp: Date
    let agentId: String?

    enum Sender: String, Codable {
        case user
        case agent
        case system
    }

    enum MessageContent: Codable {
        case text(String)
        case voice(transcription: String, audioUrl: String?)
        case toolUse(name: String, input: [String: Any])
        case toolResult(toolUseId: String, output: String)

        private enum CodingKeys: String, CodingKey {
            case type
            case text
            case transcription
            case audioUrl = "audio_url"
            case name
            case input
            case toolUseId = "tool_use_id"
            case output
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let type = try container.decode(String.self, forKey: .type)

            switch type {
            case "text":
                let text = try container.decode(String.self, forKey: .text)
                self = .text(text)

            case "voice":
                let transcription = try container.decode(String.self, forKey: .transcription)
                let audioUrl = try container.decodeIfPresent(String.self, forKey: .audioUrl)
                self = .voice(transcription: transcription, audioUrl: audioUrl)

            case "tool_use":
                let name = try container.decode(String.self, forKey: .name)
                let input = try container.decode([String: Any].self, forKey: .input)
                self = .toolUse(name: name, input: input)

            case "tool_result":
                let toolUseId = try container.decode(String.self, forKey: .toolUseId)
                let output = try container.decode(String.self, forKey: .output)
                self = .toolResult(toolUseId: toolUseId, output: output)

            default:
                throw DecodingError.dataCorruptedError(
                    forKey: .type,
                    in: container,
                    debugDescription: "Unknown content type: \(type)"
                )
            }
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)

            switch self {
            case .text(let text):
                try container.encode("text", forKey: .type)
                try container.encode(text, forKey: .text)

            case .voice(let transcription, let audioUrl):
                try container.encode("voice", forKey: .type)
                try container.encode(transcription, forKey: .transcription)
                try container.encodeIfPresent(audioUrl, forKey: .audioUrl)

            case .toolUse(let name, let input):
                try container.encode("tool_use", forKey: .type)
                try container.encode(name, forKey: .name)
                // Note: Encoding [String: Any] requires custom handling

            case .toolResult(let toolUseId, let output):
                try container.encode("tool_result", forKey: .type)
                try container.encode(toolUseId, forKey: .toolUseId)
                try container.encode(output, forKey: .output)
            }
        }
    }

    enum CodingKeys: String, CodingKey {
        case id
        case sessionId = "session_id"
        case sender
        case content
        case timestamp
        case agentId = "agent_id"
    }
}

// Helper extension for Dictionary decoding
extension KeyedDecodingContainer {
    func decode(_ type: [String: Any].Type, forKey key: K) throws -> [String: Any] {
        let container = try self.nestedContainer(keyedBy: JSONCodingKeys.self, forKey: key)
        return try container.decode(type)
    }

    func decode(_ type: [Any].Type, forKey key: K) throws -> [Any] {
        var container = try self.nestedUnkeyedContainer(forKey: key)
        return try container.decode(type)
    }
}

extension KeyedDecodingContainer where K == JSONCodingKeys {
    func decode(_ type: [String: Any].Type) throws -> [String: Any] {
        var dictionary = [String: Any]()
        for key in allKeys {
            if let value = try? decode(Bool.self, forKey: key) {
                dictionary[key.stringValue] = value
            } else if let value = try? decode(Int.self, forKey: key) {
                dictionary[key.stringValue] = value
            } else if let value = try? decode(Double.self, forKey: key) {
                dictionary[key.stringValue] = value
            } else if let value = try? decode(String.self, forKey: key) {
                dictionary[key.stringValue] = value
            } else if let value = try? decode([String: Any].self, forKey: key) {
                dictionary[key.stringValue] = value
            } else if let value = try? decode([Any].self, forKey: key) {
                dictionary[key.stringValue] = value
            }
        }
        return dictionary
    }
}

extension UnkeyedDecodingContainer {
    mutating func decode(_ type: [Any].Type) throws -> [Any] {
        var array: [Any] = []
        while !isAtEnd {
            if let value = try? decode(Bool.self) {
                array.append(value)
            } else if let value = try? decode(Int.self) {
                array.append(value)
            } else if let value = try? decode(Double.self) {
                array.append(value)
            } else if let value = try? decode(String.self) {
                array.append(value)
            } else if let value = try? decode([String: Any].self) {
                array.append(value)
            } else if let value = try? decode([Any].self) {
                array.append(value)
            }
        }
        return array
    }

    mutating func decode(_ type: [String: Any].Type) throws -> [String: Any] {
        let container = try nestedContainer(keyedBy: JSONCodingKeys.self)
        return try container.decode(type)
    }
}

struct JSONCodingKeys: CodingKey {
    var stringValue: String
    var intValue: Int?

    init?(stringValue: String) {
        self.stringValue = stringValue
    }

    init?(intValue: Int) {
        self.init(stringValue: "\(intValue)")
        self.intValue = intValue
    }
}
