//
//  Configuration.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import Foundation

class Configuration {
    static let shared = Configuration()

    struct Gateway {
        var url: String
        var apiKey: String
    }

    struct Voice {
        var sttProvider: String
        var sttApiKey: String
        var ttsProvider: String
        var ttsApiKey: String
        var ttsVoiceId: String
        var vadSensitivity: Float
        var silenceTimeoutMs: Int
        var wakeWordEnabled: Bool
        var wakeWord: String
    }

    struct UI {
        var theme: String
        var hapticFeedback: Bool
        var soundFeedback: Bool
    }

    var gateway: Gateway
    var voice: Voice
    var ui: UI

    private init() {
        // Load from config file or use defaults
        self.gateway = Gateway(
            url: "wss://gateway.openclaw.com/ws",
            apiKey: ""
        )

        self.voice = Voice(
            sttProvider: "deepgram",
            sttApiKey: "",
            ttsProvider: "elevenlabs",
            ttsApiKey: "",
            ttsVoiceId: "",
            vadSensitivity: 0.5,
            silenceTimeoutMs: 1500,
            wakeWordEnabled: false,
            wakeWord: "hey alvin"
        )

        self.ui = UI(
            theme: "system",
            hapticFeedback: true,
            soundFeedback: true
        )

        // Try to load from config.json
        loadFromFile()

        // Load API keys from Keychain
        loadKeysFromKeychain()
    }

    private func loadFromFile() {
        guard let url = Bundle.main.url(forResource: "config", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return
        }

        if let gatewayDict = json["gateway"] as? [String: Any] {
            if let urlString = gatewayDict["url"] as? String {
                gateway.url = urlString
            }
            if let apiKey = gatewayDict["api_key"] as? String {
                gateway.apiKey = apiKey
            }
        }

        if let voiceDict = json["voice"] as? [String: Any] {
            if let sttProvider = voiceDict["stt_provider"] as? String {
                voice.sttProvider = sttProvider
            }
            if let ttsProvider = voiceDict["tts_provider"] as? String {
                voice.ttsProvider = ttsProvider
            }
            if let ttsVoiceId = voiceDict["tts_voice_id"] as? String {
                voice.ttsVoiceId = ttsVoiceId
            }
            if let vadSensitivity = voiceDict["vad_sensitivity"] as? Double {
                voice.vadSensitivity = Float(vadSensitivity)
            }
            if let silenceTimeout = voiceDict["silence_timeout_ms"] as? Int {
                voice.silenceTimeoutMs = silenceTimeout
            }
            if let wakeWordEnabled = voiceDict["wake_word_enabled"] as? Bool {
                voice.wakeWordEnabled = wakeWordEnabled
            }
            if let wakeWord = voiceDict["wake_word"] as? String {
                voice.wakeWord = wakeWord
            }
        }

        if let uiDict = json["ui"] as? [String: Any] {
            if let theme = uiDict["theme"] as? String {
                ui.theme = theme
            }
            if let haptic = uiDict["haptic_feedback"] as? Bool {
                ui.hapticFeedback = haptic
            }
            if let sound = uiDict["sound_feedback"] as? Bool {
                ui.soundFeedback = sound
            }
        }
    }

    private func loadKeysFromKeychain() {
        let keychain = KeychainManager.shared

        if let gatewayKey = keychain.get(key: "gateway_api_key") {
            gateway.apiKey = gatewayKey
        }
        if let sttKey = keychain.get(key: "stt_api_key") {
            voice.sttApiKey = sttKey
        }
        if let ttsKey = keychain.get(key: "tts_api_key") {
            voice.ttsApiKey = ttsKey
        }
    }

    func saveKeysToKeychain() {
        let keychain = KeychainManager.shared

        keychain.set(key: "gateway_api_key", value: gateway.apiKey)
        keychain.set(key: "stt_api_key", value: voice.sttApiKey)
        keychain.set(key: "tts_api_key", value: voice.ttsApiKey)
    }
}
