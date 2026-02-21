//
//  MessageBubble.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import SwiftUI

struct MessageBubble: View {
    let message: Message

    var body: some View {
        HStack {
            if message.sender == .user {
                Spacer(minLength: 60)
            }

            VStack(alignment: message.sender == .user ? .trailing : .leading, spacing: 4) {
                // Message content
                MessageContentView(content: message.content)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(backgroundColor)
                    .foregroundStyle(textColor)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                // Timestamp
                Text(message.timestamp.timeAgo())
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if message.sender != .user {
                Spacer(minLength: 60)
            }
        }
    }

    private var backgroundColor: Color {
        switch message.sender {
        case .user:
            return .blue
        case .agent:
            return .appSecondaryBackground
        case .system:
            return .gray.opacity(0.2)
        }
    }

    private var textColor: Color {
        switch message.sender {
        case .user:
            return .white
        case .agent, .system:
            return .primary
        }
    }
}

struct MessageContentView: View {
    let content: Message.MessageContent

    var body: some View {
        switch content {
        case .text(let text):
            Text(text)
                .textSelection(.enabled)

        case .voice(let transcription, _):
            HStack(spacing: 8) {
                Image(systemName: "waveform")
                    .font(.caption)
                Text(transcription)
            }
            .textSelection(.enabled)

        case .toolUse(let name, let input):
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: "hammer.fill")
                        .font(.caption)
                    Text("Using tool: \(name)")
                        .font(.caption)
                        .fontWeight(.semibold)
                }

                if !input.isEmpty {
                    Text("Parameters: \(input.count) items")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

        case .toolResult(_, let output):
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                    Text("Tool result")
                        .font(.caption)
                        .fontWeight(.semibold)
                }

                Text(output.truncated(to: 200))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        MessageBubble(message: Message(
            id: "1",
            sessionId: "session",
            sender: .user,
            content: .text("Hello, how are you?"),
            timestamp: Date(),
            agentId: nil
        ))

        MessageBubble(message: Message(
            id: "2",
            sessionId: "session",
            sender: .agent,
            content: .text("I'm doing well, thank you! How can I help you today?"),
            timestamp: Date(),
            agentId: nil
        ))

        MessageBubble(message: Message(
            id: "3",
            sessionId: "session",
            sender: .user,
            content: .voice(transcription: "What's the weather like?", audioUrl: nil),
            timestamp: Date(),
            agentId: nil
        ))
    }
    .padding()
}
