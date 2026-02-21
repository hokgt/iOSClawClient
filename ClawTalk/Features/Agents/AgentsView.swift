//
//  AgentsView.swift
//  ClawTalk
//
//  Created on 2026-02-22.
//

import SwiftUI

struct AgentsView: View {
    @StateObject private var viewModel = AgentsViewModel()
    @EnvironmentObject var connectionManager: ConnectionManager

    var body: some View {
        NavigationStack {
            List {
                if viewModel.agents.isEmpty {
                    ContentUnavailableView(
                        "No Agents",
                        systemImage: "brain.head.profile",
                        description: Text("Connect to the gateway to see available agents")
                    )
                } else {
                    ForEach(viewModel.agents) { agent in
                        AgentRow(
                            agent: agent,
                            isSelected: connectionManager.currentAgent?.id == agent.id
                        )
                        .onTapGesture {
                            viewModel.selectAgent(agent)
                            connectionManager.currentAgent = agent
                        }
                    }
                }
            }
            .navigationTitle("Agents")
            .refreshable {
                await viewModel.refreshAgents()
            }
        }
        .onAppear {
            viewModel.setup(connectionManager: connectionManager)
        }
    }
}

struct AgentRow: View {
    let agent: Agent
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(agent.isOnline ? Color.green : Color.gray)
                    .frame(width: 50, height: 50)

                if let avatarUrl = agent.avatarUrl,
                   let url = URL(string: avatarUrl) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Image(systemName: "brain.head.profile")
                            .foregroundStyle(.white)
                    }
                    .frame(width: 50, height: 50)
                    .clipShape(Circle())
                } else {
                    Image(systemName: "brain.head.profile")
                        .foregroundStyle(.white)
                }

                // Online indicator
                if agent.isOnline {
                    Circle()
                        .fill(.green)
                        .frame(width: 12, height: 12)
                        .overlay(
                            Circle()
                                .stroke(Color.white, lineWidth: 2)
                        )
                        .offset(x: 18, y: 18)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(agent.name)
                    .font(.headline)

                if let description = agent.description {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                if !agent.capabilities.isEmpty {
                    Text(agent.capabilities.prefix(3).joined(separator: " • "))
                        .font(.caption2)
                        .foregroundStyle(.blue)
                }
            }

            Spacer()

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.blue)
            }
        }
        .padding(.vertical, 4)
    }
}

@MainActor
class AgentsViewModel: ObservableObject {
    @Published var agents: [Agent] = []

    private var connectionManager: ConnectionManager?
    private let dataStore = DataStore.shared

    func setup(connectionManager: ConnectionManager) {
        self.connectionManager = connectionManager
        loadAgents()
    }

    func loadAgents() {
        Task {
            do {
                let loadedAgents = try dataStore.fetchAgents()
                self.agents = loadedAgents
            } catch {
                print("Failed to load agents: \(error)")
            }
        }
    }

    func refreshAgents() async {
        // In a real implementation, this would fetch agents from the server
        // For now, just reload from storage
        loadAgents()
    }

    func selectAgent(_ agent: Agent) {
        UserDefaults.standard.set(agent.id, forKey: UserDefaults.Keys.selectedAgentId)

        // Update last active time
        Task {
            try? dataStore.updateAgent(agent)
        }
    }
}

#Preview {
    AgentsView()
        .environmentObject(ConnectionManager())
}
