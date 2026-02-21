//
//  Extensions.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation
import SwiftUI

// MARK: - Date Extensions

extension Date {
    func timeAgo() -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: self, relativeTo: Date())
    }

    func formatted(_ format: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.string(from: self)
    }
}

// MARK: - String Extensions

extension String {
    var isBlank: Bool {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func truncated(to length: Int, trailing: String = "...") -> String {
        if self.count > length {
            return String(self.prefix(length)) + trailing
        }
        return self
    }
}

// MARK: - Color Extensions

extension Color {
    static let appPrimary = Color.blue
    static let appSecondary = Color.gray
    static let appBackground = Color(uiColor: .systemBackground)
    static let appSecondaryBackground = Color(uiColor: .secondarySystemBackground)

    // Voice state colors
    static let voiceListening = Color.blue
    static let voiceProcessing = Color.orange
    static let voiceSpeaking = Color.green
    static let voiceError = Color.red
}

// MARK: - View Extensions

extension View {
    func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    func hapticSuccess() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    func hapticError() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }

    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - Data Extensions

extension Data {
    func toPCM16() -> [Int16] {
        var samples = [Int16]()
        let sampleCount = count / MemoryLayout<Int16>.size

        withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            if let baseAddress = bytes.baseAddress {
                let buffer = baseAddress.assumingMemoryBound(to: Int16.self)
                for i in 0..<sampleCount {
                    samples.append(buffer[i])
                }
            }
        }

        return samples
    }
}

extension Array where Element == Int16 {
    func toData() -> Data {
        var data = Data()
        for sample in self {
            var value = sample
            data.append(Data(bytes: &value, count: MemoryLayout<Int16>.size))
        }
        return data
    }
}

// MARK: - Binding Extensions

extension Binding {
    func onChange(_ handler: @escaping (Value) -> Void) -> Binding<Value> {
        Binding(
            get: { self.wrappedValue },
            set: { newValue in
                self.wrappedValue = newValue
                handler(newValue)
            }
        )
    }
}

// MARK: - UserDefaults Extensions

extension UserDefaults {
    enum Keys {
        static let onboardingComplete = "onboarding_complete"
        static let selectedAgentId = "selected_agent_id"
        static let voiceEnabled = "voice_enabled"
        static let hapticEnabled = "haptic_enabled"
        static let soundEnabled = "sound_enabled"
    }
}
