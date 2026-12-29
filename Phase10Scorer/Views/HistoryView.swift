import SwiftUI

struct HistoryView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var pendingRematch: GameHistoryEntry? = nil

    var body: some View {
        NavigationStack {
            Group {
                if store.history.isEmpty {
                    ContentUnavailableView(
                        "No Past Games Yet",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("Completed Phase 10 games are saved automatically here so you can review scores or start a quick rematch.")
                    )
                } else {
                    List {
                        ForEach(store.history) { entry in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("🏆 \(entry.winnerNames.joined(separator: " & "))")
                                            .font(.headline.weight(.bold))
                                        Text("\(entry.variant.shortName) • \(entry.roundsPlayed) rounds • \(entry.completedAt.formatted(date: .abbreviated, time: .shortened))")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button("Rematch") {
                                        if store.activeGame != nil && !(store.activeGame?.rounds.isEmpty ?? true) {
                                            pendingRematch = entry
                                        } else {
                                            launchRematch(entry)
                                        }
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }

                                FlowPlayerChips(players: entry.players)
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { offsets in
                            store.deleteHistory(at: offsets)
                        }
                    }
                }
            }
            .navigationTitle("Past Games")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog(
                "Start Rematch?",
                isPresented: Binding(
                    get: { pendingRematch != nil },
                    set: { if !$0 { pendingRematch = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Start Rematch", role: .destructive) {
                    if let entry = pendingRematch {
                        launchRematch(entry)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will replace your current in-progress game.")
            }
        }
    }

    private func launchRematch(_ entry: GameHistoryEntry) {
        let input = entry.players.map { ($0.name, $0.color) }
        store.startRematch(players: input, variant: entry.variant)
        dismiss()
    }
}

private struct FlowPlayerChips: View {
    let players: [HistoryPlayerSummary]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 6)], alignment: .leading, spacing: 6) {
            ForEach(players) { p in
                HStack(spacing: 5) {
                    Circle()
                        .fill(p.color.color)
                        .frame(width: 8, height: 8)
                    Text("#\(p.rank) \(p.name)")
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text("\(p.totalScore)")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
    }
}
