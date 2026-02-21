//
//  NotificationService.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import UserNotifications

@MainActor
class NotificationService: NSObject, ObservableObject {
    static let shared = NotificationService()

    private override init() {
        super.init()
        setupNotificationCenter()
    }

    private func setupNotificationCenter() {
        UNUserNotificationCenter.current().delegate = self
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .sound, .badge]
            )
        } catch {
            print("Failed to request notification authorization: \(error)")
            return false
        }
    }

    func scheduleNotification(
        title: String,
        body: String,
        identifier: String = UUID().uuidString,
        delay: TimeInterval = 0
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = delay > 0
            ? UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
            : nil

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule notification: \(error)")
            }
        }
    }

    func showMessageNotification(from agentName: String, message: String) {
        scheduleNotification(
            title: agentName,
            body: message,
            identifier: "message_\(UUID().uuidString)"
        )
    }

    func showVoiceNotification(state: String) {
        scheduleNotification(
            title: "Voice Session",
            body: state,
            identifier: "voice_state"
        )
    }

    func clearAllNotifications() {
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    }

    func clearNotification(identifier: String) {
        UNUserNotificationCenter.current().removeDeliveredNotifications(
            withIdentifiers: [identifier]
        )
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension NotificationService: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .sound, .badge])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo

        Task { @MainActor in
            handleNotificationResponse(response, userInfo: userInfo)
        }

        completionHandler()
    }

    private func handleNotificationResponse(
        _ response: UNNotificationResponse,
        userInfo: [AnyHashable: Any]
    ) {
        // Handle notification tap
        let identifier = response.notification.request.identifier

        if identifier.hasPrefix("message_") {
            // Open chat view
            NotificationCenter.default.post(
                name: NSNotification.Name("OpenChat"),
                object: nil
            )
        } else if identifier == "voice_state" {
            // Open voice overlay
            NotificationCenter.default.post(
                name: NSNotification.Name("OpenVoice"),
                object: nil
            )
        }
    }
}
