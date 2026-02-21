//
//  VoiceOverlayView.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import SwiftUI

struct VoiceOverlayView: View {
    @StateObject private var viewModel = VoiceViewModel()
    @EnvironmentObject var voiceEngine: VoiceEngine
    @EnvironmentObject var connectionManager: ConnectionManager
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            // Background
            Color.black.opacity(0.8)
                .ignoresSafeArea()

            VStack(spacing: 40) {
                // Agent info
                VStack(spacing: 8) {
                    if let agent = connectionManager.currentAgent {
                        Text(agent.name)
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                    } else {
                        Text("AI Agent")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                    }

                    Text(stateText)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                }

                // Waveform visualization
                WaveformView(state: voiceEngine.voiceState)
                    .frame(height: 120)
                    .padding(.horizontal, 40)

                // Transcript
                if !voiceEngine.currentTranscript.isEmpty {
                    Text(voiceEngine.currentTranscript)
                        .font(.body)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .frame(minHeight: 60)
                }

                // Control button
                Button(action: {
                    handleButtonTap()
                }) {
                    ZStack {
                        Circle()
                            .fill(buttonColor)
                            .frame(width: 80, height: 80)

                        Image(systemName: buttonIcon)
                            .font(.system(size: 32))
                            .foregroundStyle(.white)
                    }
                }
                .disabled(voiceEngine.voiceState == .processing)

                // Close button
                Button(action: {
                    stopAndDismiss()
                }) {
                    Text("Close")
                        .font(.body)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Capsule())
                }
            }
        }
        .onAppear {
            viewModel.setup(
                voiceEngine: voiceEngine,
                connectionManager: connectionManager
            )
            startVoiceSession()
        }
        .onDisappear {
            viewModel.cleanup()
        }
    }

    private var stateText: String {
        switch voiceEngine.voiceState {
        case .idle:
            return "Ready"
        case .listening:
            return "Listening..."
        case .processing:
            return "Processing..."
        case .speaking:
            return "Speaking..."
        case .error(let message):
            return "Error: \(message)"
        }
    }

    private var buttonColor: Color {
        switch voiceEngine.voiceState {
        case .idle:
            return .blue
        case .listening:
            return .red
        case .processing:
            return .orange
        case .speaking:
            return .green
        case .error:
            return .red
        }
    }

    private var buttonIcon: String {
        switch voiceEngine.voiceState {
        case .idle:
            return "mic.fill"
        case .listening:
            return "stop.fill"
        case .processing:
            return "ellipsis"
        case .speaking:
            return "speaker.wave.2.fill"
        case .error:
            return "exclamationmark.triangle.fill"
        }
    }

    private func handleButtonTap() {
        Task {
            switch voiceEngine.voiceState {
            case .idle:
                try? await voiceEngine.startListening()

            case .listening:
                await voiceEngine.stopListening()

            case .speaking:
                voiceEngine.stopSpeaking()

            default:
                break
            }
        }
    }

    private func startVoiceSession() {
        Task {
            do {
                try await connectionManager.startVoice(
                    agentId: connectionManager.currentAgent?.id
                )
                try await voiceEngine.startListening()
            } catch {
                print("Failed to start voice session: \(error)")
            }
        }
    }

    private func stopAndDismiss() {
        Task {
            if voiceEngine.voiceState == .listening {
                await voiceEngine.stopListening()
            }

            try? await connectionManager.stopVoice()
            dismiss()
        }
    }
}

struct WaveformView: View {
    let state: VoiceEngine.VoiceState

    @State private var animationPhase = 0.0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<20, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(barColor)
                    .frame(width: 4)
                    .frame(height: barHeight(for: index))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: state)
        .onAppear {
            if case .listening = state {
                startAnimation()
            }
        }
        .onChange(of: state) { _, newState in
            if case .listening = newState {
                startAnimation()
            }
        }
    }

    private var barColor: Color {
        switch state {
        case .listening:
            return .voiceListening
        case .processing:
            return .voiceProcessing
        case .speaking:
            return .voiceSpeaking
        case .error:
            return .voiceError
        default:
            return .gray
        }
    }

    private func barHeight(for index: Int) -> CGFloat {
        switch state {
        case .listening:
            // Animated wave effect
            let phase = (animationPhase + Double(index) * 0.3).truncatingRemainder(dividingBy: 2 * .pi)
            return 20 + abs(sin(phase)) * 80

        case .processing:
            // Pulsing effect
            return 40 + abs(sin(animationPhase)) * 40

        case .speaking:
            // Random-ish heights
            return CGFloat.random(in: 30...100)

        default:
            return 20
        }
    }

    private func startAnimation() {
        Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { timer in
            animationPhase += 0.1
        }
    }
}

#Preview {
    VoiceOverlayView()
        .environmentObject(VoiceEngine())
        .environmentObject(ConnectionManager())
}
