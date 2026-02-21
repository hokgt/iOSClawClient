//
//  ChatView.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import SwiftUI

struct ChatView: View {
    @StateObject private var viewModel = ChatViewModel()
    @EnvironmentObject var connectionManager: ConnectionManager
    @EnvironmentObject var voiceEngine: VoiceEngine
    @EnvironmentObject var appState: AppState

    @State private var messageText = ""
    @FocusState private var isMessageFieldFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Connection status bar
                if !connectionManager.isConnected {
                    ConnectionStatusBar()
                }

                // Messages list
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.messages) { message in
                                MessageBubble(message: message)
                                    .id(message.id)
                            }

                            if viewModel.isAgentTyping {
                                TypingIndicator()
                            }
                        }
                        .padding()
                    }
                    .onChange(of: viewModel.messages.count) { _, _ in
                        if let lastMessage = viewModel.messages.last {
                            withAnimation {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }

                // Input area
                HStack(spacing: 12) {
                    // Voice button
                    Button(action: {
                        appState.isVoiceOverlayPresented = true
                    }) {
                        Image(systemName: "waveform.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(.blue)
                    }

                    // Text field
                    TextField("Message...", text: $messageText, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(1...5)
                        .focused($isMessageFieldFocused)
                        .onSubmit {
                            sendMessage()
                        }

                    // Send button
                    Button(action: sendMessage) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(messageText.isEmpty ? .gray : .blue)
                    }
                    .disabled(messageText.isEmpty)
                }
                .padding()
                .background(Color.appSecondaryBackground)
            }
            .navigationTitle("Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: {
                            viewModel.clearMessages()
                        }) {
                            Label("Clear Messages", systemImage: "trash")
                        }

                        Button(action: {
                            connectionManager.disconnect()
                            connectionManager.connect()
                        }) {
                            Label("Reconnect", systemImage: "arrow.clockwise")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .onAppear {
            viewModel.setup(connectionManager: connectionManager)
        }
    }

    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        viewModel.sendMessage(text: text)
        messageText = ""
        isMessageFieldFocused = false
        hideKeyboard()
    }
}

struct ConnectionStatusBar: View {
    var body: some View {
        HStack {
            Image(systemName: "antenna.radiowaves.left.and.right.slash")
                .foregroundStyle(.red)
            Text("Disconnected")
                .font(.caption)
                .foregroundStyle(.red)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.red.opacity(0.1))
    }
}

struct TypingIndicator: View {
    @State private var animationAmount = 0.0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(Color.gray)
                    .frame(width: 8, height: 8)
                    .opacity(animationAmount == Double(index) ? 0.4 : 1.0)
            }
        }
        .padding()
        .background(Color.appSecondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever()) {
                animationAmount = 1.0
            }
        }
    }
}

#Preview {
    ChatView()
        .environmentObject(ConnectionManager())
        .environmentObject(VoiceEngine())
        .environmentObject(AppState())
}
