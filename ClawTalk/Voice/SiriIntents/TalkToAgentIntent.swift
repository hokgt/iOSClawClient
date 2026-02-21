//
//  TalkToAgentIntent.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import AppIntents

@available(iOS 16.0, *)
struct TalkToAgentIntent: AppIntent {
    static var title: LocalizedStringResource = "Talk to Agent"
    static var description = IntentDescription("Start a voice conversation with your AI agent")

    static var openAppWhenRun: Bool = true

    @Parameter(title: "Agent Name", default: nil)
    var agentName: String?

    @MainActor
    func perform() async throws -> some IntentResult {
        // This will open the app and trigger voice mode
        // The app will handle the rest via URL scheme or notification

        // Post notification to trigger voice mode
        NotificationCenter.default.post(
            name: NSNotification.Name("TalkToAgentIntent"),
            object: nil,
            userInfo: ["agentName": agentName as Any]
        )

        return .result()
    }
}

@available(iOS 16.0, *)
struct SendMessageIntent: AppIntent {
    static var title: LocalizedStringResource = "Send Message to Agent"
    static var description = IntentDescription("Send a text message to your AI agent")

    static var openAppWhenRun: Bool = false

    @Parameter(title: "Message")
    var message: String

    @Parameter(title: "Agent Name", default: nil)
    var agentName: String?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        // Post notification to send message
        NotificationCenter.default.post(
            name: NSNotification.Name("SendMessageIntent"),
            object: nil,
            userInfo: [
                "message": message,
                "agentName": agentName as Any
            ]
        )

        return .result(dialog: "Message sent to \(agentName ?? "agent")")
    }
}

@available(iOS 16.0, *)
struct AppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: TalkToAgentIntent(),
            phrases: [
                "Talk to \(.applicationName)",
                "Start conversation with \(.applicationName)",
                "Voice chat with my agent"
            ],
            shortTitle: "Talk to Agent",
            systemImageName: "mic.circle.fill"
        )

        AppShortcut(
            intent: SendMessageIntent(),
            phrases: [
                "Send message to \(.applicationName)",
                "Message my agent"
            ],
            shortTitle: "Send Message",
            systemImageName: "message.circle.fill"
        )
    }
}
