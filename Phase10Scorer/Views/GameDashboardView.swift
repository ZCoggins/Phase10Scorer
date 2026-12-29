import SwiftUI

private enum DashboardTab: String, CaseIterable {
    case players = "Players"
    case scoreSheet = "Score Sheet"
}

private struct RoundSheetConfig: Identifiable {
    let id = UUID()
    let editIndex: Int?
    let isTiebreaker: Bool
}

struct GameDashboardView: View {
    @Environment(GameStore.self) private var store

    @State private var selectedTab: DashboardTab = .players
    @State private var roundSheetConfig: RoundSheetConfig? = nil
    @State private var showingPhases = false
    @State private var showingHistory = false
    @State private var showingWinnerSheet = false
    @State private var confirmingUndo = false
    @State private var confirmingNewGame = false

    var body: some View {
        NavigationStack {
            Group {
                if let game = store.activeGame, let computed = store.computedState {
                    ScrollView {
                        VStack(spacing: 14) {
                            // Top status strip: Round, Variant, Tappable Dealer pill
                            statusStrip(game: game, computed: computed)

                            // Outcome Banner (Winner or Tiebreaker)
                            outcomeBanner(game: game, computed: computed)

                            // Segmented Tab Control + Sort toggle
                            HStack(spacing: 10) {
                                Picker("View", selection: $selectedTab) {
                                    Text("Players").tag(DashboardTab.players)
                                    Text("Score Sheet (\(game.rounds.count))").tag(DashboardTab.scoreSheet)
                                }
                                .pickerStyle(.segmented)

                                if selectedTab == .players {
                                    Button {
                                        store.sortMode = (store.sortMode == .rank) ? .seating : .rank
                                    } label: {
                                        Image(systemName: store.sortMode == .rank ? "trophy" : "person.3")
                                            .font(.subheadline.weight(.semibold))
                                            .frame(width: 36, height: 32)
                                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    }
                                    .accessibilityLabel("Sort \(store.sortMode.label)")
                                }
                            }

                            // Active Panel
                            if selectedTab == .players {
                                let ordered = store.sortMode == .rank ? computed.sortedByRank : computed.seatingOrder
                                LazyVStack(spacing: 12) {
                                    ForEach(ordered) { st in
                                        PlayerCardView(
                                            stats: st,
                                            variant: computed.variant,
                                            totalPhases: computed.totalPhases,
                                            isDealer: st.player.seatIndex == computed.currentDealerIndex && computed.outcome.state != .winner,
                                            isLeader: st.rank == 1 && !game.rounds.isEmpty,
                                            onChangeColor: { newColor in
                                                store.updatePlayerColor(playerID: st.player.id, color: newColor)
                                            }
                                        )
                                    }
                                }
                            } else {
                                ScoreSheetView(
                                    game: game,
                                    computed: computed,
                                    onScoreRound: {
                                        roundSheetConfig = RoundSheetConfig(
                                            editIndex: nil,
                                            isTiebreaker: computed.outcome.state == .tiebreaker
                                        )
                                    },
                                    onEditRound: { idx in
                                        roundSheetConfig = RoundSheetConfig(editIndex: idx, isTiebreaker: false)
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                    }
                    .background(Color(.systemGroupedBackground))
                    .safeAreaInset(edge: .bottom) {
                        bottomActionBar(game: game, computed: computed)
                    }
                    .navigationTitle("Phase 10")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItemGroup(placement: .topBarLeading) {
                            Button {
                                showingPhases = true
                            } label: {
                                Image(systemName: "book.pages")
                            }
                            .accessibilityLabel("Phase Reference")

                            Button {
                                showingHistory = true
                            } label: {
                                Image(systemName: "clock.arrow.circlepath")
                            }
                            .accessibilityLabel("Past Games")
                        }

                        ToolbarItem(placement: .topBarTrailing) {
                            Menu {
                                Button {
                                    store.sortMode = (store.sortMode == .rank) ? .seating : .rank
                                } label: {
                                    Label(
                                        store.sortMode == .rank ? "Sort by Seating Order" : "Sort by Rank",
                                        systemImage: "arrow.up.arrow.down"
                                    )
                                }

                                if !game.rounds.isEmpty {
                                    Button(role: .destructive) {
                                        confirmingUndo = true
                                    } label: {
                                        Label("Undo Round \(game.rounds.count)", systemImage: "arrow.uturn.backward")
                                    }
                                }

                                Divider()

                                Button(role: .destructive) {
                                    if game.rounds.isEmpty || computed.outcome.state == .winner {
                                        store.endActiveGame()
                                    } else {
                                        confirmingNewGame = true
                                    }
                                } label: {
                                    Label("New Game Setup", systemImage: "plus.square")
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                            }
                        }
                    }
                    .sheet(item: $roundSheetConfig) { cfg in
                        RoundEntrySheet(
                            game: game,
                            editIndex: cfg.editIndex,
                            isTiebreaker: cfg.isTiebreaker
                        )
                    }
                    .sheet(isPresented: $showingWinnerSheet) {
                        WinnerSheet(
                            game: game,
                            computed: computed,
                            onReviewScoreSheet: {
                                showingWinnerSheet = false
                                selectedTab = .scoreSheet
                            },
                            onRematch: {
                                showingWinnerSheet = false
                                let input = game.players.map { ($0.name, $0.color) }
                                store.startRematch(players: input, variant: game.variant)
                            },
                            onNewSetup: {
                                showingWinnerSheet = false
                                store.endActiveGame()
                            }
                        )
                    }
                    .onChange(of: store.shouldPresentWinnerSheet) { _, shouldShow in
                        if shouldShow {
                            showingWinnerSheet = true
                            store.shouldPresentWinnerSheet = false
                        }
                    }
                    .confirmationDialog(
                        "Undo Round \(game.rounds.count)?",
                        isPresented: $confirmingUndo,
                        titleVisibility: .visible
                    ) {
                        Button("Undo Round \(game.rounds.count)", role: .destructive) {
                            store.undoLastRound()
                        }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("Every player's score and phase progress will revert to Round \(max(0, game.rounds.count - 1)).")
                    }
                    .confirmationDialog(
                        "Start a New Game?",
                        isPresented: $confirmingNewGame,
                        titleVisibility: .visible
                    ) {
                        Button("Discard Current Game", role: .destructive) {
                            store.endActiveGame()
                        }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("Your current in-progress game will be cleared. Finished games remain in History.")
                    }
                }
            }
            .sheet(isPresented: $showingPhases) {
                PhaseReferenceSheet()
            }
            .sheet(isPresented: $showingHistory) {
                HistoryView()
            }
        }
    }

    @ViewBuilder
    private func statusStrip(game: ActiveGame, computed: ComputedGameState) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // Round Pill
                let roundText: String = {
                    switch computed.outcome.state {
                    case .winner:
                        return "\(game.rounds.count) \(game.rounds.count == 1 ? "Round" : "Rounds") • Final"
                    case .tiebreaker:
                        return "Tiebreaker • R\(computed.nextRoundNumber)"
                    case .active:
                        return "Round \(computed.nextRoundNumber)"
                    }
                }()

                Text(roundText)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.accentColor.opacity(0.14), in: Capsule())
                    .foregroundStyle(Color.accentColor)

                // Variant Pill
                Text(computed.variant.shortName)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                    .foregroundStyle(.secondary)

                // Dealer Pill (tap to rotate dealer)
                if let dealer = computed.currentDealer, computed.outcome.state != .winner {
                    Button {
                        store.rotateDealerManually()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "suit.club.fill")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                            Text("Dealer: \(dealer.name)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private func outcomeBanner(game: ActiveGame, computed: ComputedGameState) -> some View {
        switch computed.outcome.state {
        case .winner:
            if let winner = computed.outcome.winners.first {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        Text("🏆")
                            .font(.title2)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(winner.player.name) wins the game!")
                                .font(.headline.weight(.bold))
                            let tieNote = computed.outcome.finishersCount > 1
                                ? " Won lowest-score tie-breaker among \(computed.outcome.finishersCount) finishers."
                                : ""
                            Text("Completed all \(computed.totalPhases) phases with \(winner.totalScore) pts.\(tieNote)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    HStack(spacing: 10) {
                        Button("View Summary") {
                            showingWinnerSheet = true
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button("Play Again") {
                            let input = game.players.map { ($0.name, $0.color) }
                            store.startRematch(players: input, variant: game.variant)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                }
                .padding(14)
                .background(Color.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.green.opacity(0.35), lineWidth: 1)
                )
            }

        case .tiebreaker:
            let names = computed.outcome.tiedLeaders.map(\.player.name).joined(separator: " & ")
            let score = computed.outcome.tiedLeaders.first?.totalScore ?? 0
            VStack(alignment: .leading, spacing: 8) {
                Label("Sudden-Death Tiebreaker!", systemImage: "bolt.fill")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.orange)
                Text("\(names) finished all phases tied at \(score) pts. Play one more hand of Phase \(computed.variant.sequence.last ?? 10) to break the tie.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.orange.opacity(0.4), lineWidth: 1)
            )

        case .active:
            EmptyView()
        }
    }

    @ViewBuilder
    private func bottomActionBar(game: ActiveGame, computed: ComputedGameState) -> some View {
        VStack(spacing: 0) {
            Divider()
            Group {
                if computed.outcome.state == .winner {
                    HStack(spacing: 10) {
                        Button {
                            showingWinnerSheet = true
                        } label: {
                            Text("Summary")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.bordered)

                        Button {
                            let input = game.players.map { ($0.name, $0.color) }
                            store.startRematch(players: input, variant: game.variant)
                        } label: {
                            Label("Play Again", systemImage: "arrow.clockwise")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    Button {
                        roundSheetConfig = RoundSheetConfig(
                            editIndex: nil,
                            isTiebreaker: computed.outcome.state == .tiebreaker
                        )
                    } label: {
                        let label = computed.outcome.state == .tiebreaker
                            ? "Score Tiebreaker (Round \(computed.nextRoundNumber))"
                            : "Score Round \(computed.nextRoundNumber)"
                        Label(label, systemImage: "plus.circle.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(.ultraThinMaterial)
    }
}
