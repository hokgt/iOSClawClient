//
//  LiveActivityManager.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import ActivityKit

// Note: Live Activities require iOS 16.1+
// This is a placeholder implementation for the Activity structure

@available(iOS 16.1, *)
struct VoiceActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var status: String
        var transcript: String
        var agentName: String
    }

    var sessionId: String
}

@MainActor
class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published var currentActivity: Activity<VoiceActivityAttributes>?

    private init() {}

    @available(iOS 16.1, *)
    func startVoiceActivity(sessionId: String, agentName: String) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            print("Live Activities are not enabled")
            return
        }

        let attributes = VoiceActivityAttributes(sessionId: sessionId)
        let contentState = VoiceActivityAttributes.ContentState(
            status: "Listening",
            transcript: "",
            agentName: agentName
        )

        do {
            let activity = try Activity<VoiceActivityAttributes>.request(
                attributes: attributes,
                contentState: contentState,
                pushType: nil
            )
            currentActivity = activity
            print("Live Activity started: \(activity.id)")
        } catch {
            print("Failed to start Live Activity: \(error)")
        }
    }

    @available(iOS 16.1, *)
    func updateActivity(status: String, transcript: String) {
        guard let activity = currentActivity else { return }

        Task {
            let contentState = VoiceActivityAttributes.ContentState(
                status: status,
                transcript: transcript,
                agentName: activity.contentState.agentName
            )

            await activity.update(using: contentState)
        }
    }

    @available(iOS 16.1, *)
    func endActivity() {
        guard let activity = currentActivity else { return }

        Task {
            await activity.end(
                using: VoiceActivityAttributes.ContentState(
                    status: "Ended",
                    transcript: "Session complete",
                    agentName: activity.contentState.agentName
                ),
                dismissalPolicy: .after(.now + 3)
            )
            currentActivity = nil
        }
    }
}
