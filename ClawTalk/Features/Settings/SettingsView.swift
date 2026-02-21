//
//  SettingsView.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel = SettingsViewModel()
    @EnvironmentObject var connectionManager: ConnectionManager
    @EnvironmentObject var voiceEngine: VoiceEngine

    var body: some View {
        NavigationStack {
            Form {
                // Connection Section
                Section("Connection") {
                    HStack {
                        Text("Status")
                        Spacer()
                        Text(connectionManager.isConnected ? "Connected" : "Disconnected")
                            .foregroundStyle(connectionManager.isConnected ? .green : .red)
                    }

                    if let sessionId = connectionManager.sessionId {
                        Text("Session: \(sessionId.prefix(8))...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    NavigationLink("Gateway Settings") {
                        GatewaySettingsView()
                    }
                }

                // Voice Section
                Section("Voice") {
                    Toggle("Haptic Feedback", isOn: $viewModel.hapticEnabled)
                    Toggle("Sound Feedback", isOn: $viewModel.soundEnabled)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("VAD Sensitivity")
                        Slider(value: $viewModel.vadSensitivity, in: 0...1)
                        Text(String(format: "%.2f", viewModel.vadSensitivity))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Silence Timeout (ms)")
                        Slider(value: $viewModel.silenceTimeout, in: 500...3000, step: 100)
                        Text("\(Int(viewModel.silenceTimeout)) ms")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Toggle("Wake Word", isOn: $viewModel.wakeWordEnabled)
                }

                // Audio Section
                Section("Audio") {
                    HStack {
                        Text("Microphone Permission")
                        Spacer()
                        Text(voiceEngine.permissionGranted ? "Granted" : "Not Granted")
                            .foregroundStyle(voiceEngine.permissionGranted ? .green : .red)
                    }

                    if !voiceEngine.permissionGranted {
                        Button("Request Permission") {
                            voiceEngine.requestMicrophonePermission()
                        }
                    }

                    Button("Test Audio") {
                        viewModel.testAudio(voiceEngine: voiceEngine)
                    }
                }

                // Data Section
                Section("Data") {
                    Button("Clear All Messages") {
                        viewModel.showClearDataAlert = true
                    }
                    .foregroundStyle(.red)

                    Button("Export Data") {
                        viewModel.exportData()
                    }
                }

                // About Section
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("Build")
                        Spacer()
                        Text("2026.02.22")
                            .foregroundStyle(.secondary)
                    }

                    Link("Privacy Policy", destination: URL(string: "https://clawtalk.app/privacy")!)
                    Link("Terms of Service", destination: URL(string: "https://clawtalk.app/terms")!)
                    Link("GitHub", destination: URL(string: "https://github.com/hokgt/iOSClawClient")!)
                }
            }
            .navigationTitle("Settings")
        }
        .alert("Clear All Data", isPresented: $viewModel.showClearDataAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive) {
                viewModel.clearAllData()
            }
        } message: {
            Text("This will delete all messages and data. This action cannot be undone.")
        }
    }
}

struct GatewaySettingsView: View {
    @State private var gatewayUrl = Configuration.shared.gateway.url
    @State private var apiKey = Configuration.shared.gateway.apiKey
    @State private var showApiKey = false

    var body: some View {
        Form {
            Section("Gateway") {
                TextField("URL", text: $gatewayUrl)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                HStack {
                    if showApiKey {
                        TextField("API Key", text: $apiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        SecureField("API Key", text: $apiKey)
                    }

                    Button(action: { showApiKey.toggle() }) {
                        Image(systemName: showApiKey ? "eye.slash" : "eye")
                    }
                }
            }

            Section {
                Button("Save") {
                    saveSettings()
                }
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle("Gateway Settings")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func saveSettings() {
        Configuration.shared.gateway.url = gatewayUrl
        Configuration.shared.gateway.apiKey = apiKey
        Configuration.shared.saveKeysToKeychain()
    }
}

@MainActor
class SettingsViewModel: ObservableObject {
    @Published var hapticEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticEnabled, forKey: UserDefaults.Keys.hapticEnabled)
            Configuration.shared.ui.hapticFeedback = hapticEnabled
        }
    }

    @Published var soundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: UserDefaults.Keys.soundEnabled)
            Configuration.shared.ui.soundFeedback = soundEnabled
        }
    }

    @Published var vadSensitivity: Float {
        didSet {
            Configuration.shared.voice.vadSensitivity = vadSensitivity
        }
    }

    @Published var silenceTimeout: Double {
        didSet {
            Configuration.shared.voice.silenceTimeoutMs = Int(silenceTimeout)
        }
    }

    @Published var wakeWordEnabled: Bool {
        didSet {
            Configuration.shared.voice.wakeWordEnabled = wakeWordEnabled
        }
    }

    @Published var showClearDataAlert = false

    private let dataStore = DataStore.shared

    init() {
        self.hapticEnabled = UserDefaults.standard.bool(forKey: UserDefaults.Keys.hapticEnabled)
        self.soundEnabled = UserDefaults.standard.bool(forKey: UserDefaults.Keys.soundEnabled)
        self.vadSensitivity = Configuration.shared.voice.vadSensitivity
        self.silenceTimeout = Double(Configuration.shared.voice.silenceTimeoutMs)
        self.wakeWordEnabled = Configuration.shared.voice.wakeWordEnabled
    }

    func testAudio(voiceEngine: VoiceEngine) {
        Task {
            do {
                try await voiceEngine.startListening()
                try await Task.sleep(nanoseconds: 3_000_000_000) // 3 seconds
                await voiceEngine.stopListening()
            } catch {
                print("Audio test failed: \(error)")
            }
        }
    }

    func clearAllData() {
        Task {
            try? await dataStore.clearAllData()
        }
    }

    func exportData() {
        // Implementation for exporting data
        print("Exporting data...")
    }
}

#Preview {
    SettingsView()
        .environmentObject(ConnectionManager())
        .environmentObject(VoiceEngine())
}
