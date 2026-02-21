//
//  ClawTalkApp.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import SwiftUI

@main
struct ClawTalkApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppState()
    @StateObject private var connectionManager = ConnectionManager()
    @StateObject private var voiceEngine = VoiceEngine()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(connectionManager)
                .environmentObject(voiceEngine)
                .onAppear {
                    setupApp()
                }
        }
    }

    private func setupApp() {
        // Initialize connection manager with configuration
        let config = Configuration.shared
        connectionManager.configure(with: config)

        // Setup voice engine
        voiceEngine.configure(with: config)

        // Request microphone permission
        voiceEngine.requestMicrophonePermission()
    }
}

@MainActor
class AppState: ObservableObject {
    @Published var selectedTab: Tab = .chat
    @Published var isVoiceOverlayPresented = false
    @Published var isOnboardingComplete: Bool

    enum Tab {
        case chat
        case agents
        case settings
    }

    init() {
        // Check if onboarding is complete from UserDefaults
        self.isOnboardingComplete = UserDefaults.standard.bool(forKey: "onboarding_complete")
    }

    func completeOnboarding() {
        isOnboardingComplete = true
        UserDefaults.standard.set(true, forKey: "onboarding_complete")
    }
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var connectionManager: ConnectionManager
    @EnvironmentObject var voiceEngine: VoiceEngine

    var body: some View {
        if !appState.isOnboardingComplete {
            OnboardingView(onComplete: {
                appState.completeOnboarding()
            })
        } else {
            TabView(selection: $appState.selectedTab) {
                ChatView()
                    .tabItem {
                        Label("Chat", systemImage: "message.fill")
                    }
                    .tag(AppState.Tab.chat)

                AgentsView()
                    .tabItem {
                        Label("Agents", systemImage: "brain.head.profile")
                    }
                    .tag(AppState.Tab.agents)

                SettingsView()
                    .tabItem {
                        Label("Settings", systemImage: "gear")
                    }
                    .tag(AppState.Tab.settings)
            }
            .sheet(isPresented: $appState.isVoiceOverlayPresented) {
                VoiceOverlayView()
            }
        }
    }
}

struct OnboardingView: View {
    let onComplete: () -> Void
    @State private var currentPage = 0

    var body: some View {
        VStack {
            TabView(selection: $currentPage) {
                OnboardingPage(
                    title: "Welcome to ClawTalk",
                    description: "AI voice & chat communication designed for humans talking to AI agents.",
                    systemImage: "waveform.circle.fill"
                ).tag(0)

                OnboardingPage(
                    title: "Voice First",
                    description: "Tap your headphones, speak, and hear AI replies directly in your ear.",
                    systemImage: "headphones.circle.fill"
                ).tag(1)

                OnboardingPage(
                    title: "Always Connected",
                    description: "Stay connected to your AI agents with real-time communication.",
                    systemImage: "antenna.radiowaves.left.and.right.circle.fill"
                ).tag(2)
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button("Get Started") {
                onComplete()
            }
            .buttonStyle(.borderedProminent)
            .padding()
        }
    }
}

struct OnboardingPage: View {
    let title: String
    let description: String
    let systemImage: String

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: systemImage)
                .font(.system(size: 100))
                .foregroundStyle(.blue)

            Text(title)
                .font(.title)
                .fontWeight(.bold)

            Text(description)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 40)
        }
        .padding()
    }
}
