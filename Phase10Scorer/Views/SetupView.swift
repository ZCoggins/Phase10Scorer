import SwiftUI

private struct PlayerDraft: Identifiable {
    let id = UUID()
    var name: String
    var color: PlayerColor
}

struct SetupView: View {
    @Environment(GameStore.self) private var store

    @State private var players: [PlayerDraft] = [
        PlayerDraft(name: "", color: .red),
        PlayerDraft(name: "", color: .blue),
    ]
    @State private var selectedVariant: GameVariant = .classic
    @State private var startingDealerIndex: Int = 0
    @State private var errorMessage: String? = nil

    @State private var showingPhases = false
    @State private var showingHistory = false

    var body: some View {
        NavigationStack {
            Form {
                // Hero Header Section
                Section {
                    VStack(spacing: 10) {
                        HStack(spacing: 8) {
                            MiniCardBadge(label: "1", color: CardType.wild.tintColor, rotation: -7)
                            MiniCardBadge(label: "5", color: CardType.low.tintColor, rotation: -2)
                            MiniCardBadge(label: "W", color: CardType.high.tintColor, rotation: 2)
                            MiniCardBadge(label: "10", color: CardType.skip.tintColor, rotation: 7)
                        }
                        .padding(.top, 4)

                        Text("Phase 10 Scorekeeper")
                            .font(.title2.weight(.bold))

                        Text("Track phases, count remaining cards fast, and keep score across every hand.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                // Quick load last game's players
                if let lastGame = store.history.first {
                    Section {
                        Button {
                            loadPlayers(from: lastGame)
                        } label: {
                            HStack {
                                Label("Load Last Game's Players", systemImage: "arrow.counterclockwise.circle.fill")
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                Text("\(lastGame.players.count) players")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                // Players Roster
                Section {
                    ForEach(players.indices, id: \.self) { idx in
                        HStack(spacing: 12) {
                            Text("\(idx + 1)")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 18)

                            PlayerColorMenu(selected: players[idx].color) { newColor in
                                players[idx].color = newColor
                            } label: {
                                Circle()
                                    .fill(players[idx].color.color)
                                    .frame(width: 26, height: 26)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Choose color for player \(idx + 1)")

                            TextField("Player \(idx + 1)", text: $players[idx].name)
                                .textInputAutocapitalization(.words)
                                .autocorrectionDisabled()
                                .onChange(of: players[idx].name) {
                                    errorMessage = nil
                                }

                            if players.count > 2 {
                                Button(role: .destructive) {
                                    removePlayer(at: idx)
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .onMove { from, to in
                        players.move(fromOffsets: from, toOffset: to)
                    }

                    if players.count < 8 {
                        Button {
                            addPlayer()
                        } label: {
                            Label("Add Player", systemImage: "plus.circle.fill")
                                .font(.body.weight(.semibold))
                        }
                    }
                } header: {
                    HStack {
                        Text("Players (\(players.count)/8)")
                        Spacer()
                        Text("Tap color to choose")
                            .font(.caption2)
                            .textCase(nil)
                            .foregroundStyle(.secondary)
                    }
                }

                // Game Mode
                Section("Game Mode") {
                    ForEach(GameVariant.allCases) { variant in
                        Button {
                            selectedVariant = variant
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: selectedVariant == variant ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(selectedVariant == variant ? Color.accentColor : Color.secondary)
                                    .padding(.top, 2)

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(variant.displayName)
                                            .font(.body.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Text("\(variant.sequence.count) phases")
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2)
                                            .background(Color(.tertiarySystemFill), in: Capsule())
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(variant.summary)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Starting Dealer
                Section("Starting Dealer") {
                    Picker("Dealer", selection: $startingDealerIndex) {
                        ForEach(players.indices, id: \.self) { idx in
                            let trimmed = players[idx].name.trimmingCharacters(in: .whitespacesAndNewlines)
                            Text("Seat \(idx + 1): \(trimmed.isEmpty ? "Player \(idx + 1)" : trimmed)")
                                .tag(idx)
                        }
                    }

                    Button {
                        startingDealerIndex = Int.random(in: 0..<players.count)
                    } label: {
                        Label("Randomize Dealer", systemImage: "dice.fill")
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("New Game")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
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
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 0) {
                    Divider()
                    Button {
                        startGame()
                    } label: {
                        Label("Deal & Start Game", systemImage: "suit.spade.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .background(.ultraThinMaterial)
            }
            .sheet(isPresented: $showingPhases) {
                PhaseReferenceSheet()
            }
            .sheet(isPresented: $showingHistory) {
                HistoryView()
            }
        }
    }

    private func addPlayer() {
        guard players.count < 8 else { return }
        let used = Set(players.map(\.color))
        let nextColor = PlayerColor.allCases.first { !used.contains($0) }
            ?? PlayerColor.allCases[players.count % PlayerColor.allCases.count]
        players.append(PlayerDraft(name: "", color: nextColor))
    }

    private func removePlayer(at idx: Int) {
        guard players.count > 2, players.indices.contains(idx) else { return }
        players.remove(at: idx)
        if startingDealerIndex >= players.count {
            startingDealerIndex = 0
        }
    }

    private func loadPlayers(from historyEntry: GameHistoryEntry) {
        let loaded = historyEntry.players.prefix(8).map {
            PlayerDraft(name: $0.name, color: $0.color)
        }
        guard loaded.count >= 2 else { return }
        players = loaded
        selectedVariant = historyEntry.variant
        startingDealerIndex = 0
        errorMessage = nil
    }

    private func startGame() {
        errorMessage = nil
        let cleaned: [(name: String, color: PlayerColor)] = players.enumerated().map { idx, item in
            let trimmed = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            return (trimmed.isEmpty ? "Player \(idx + 1)" : trimmed, item.color)
        }

        var seen = Set<String>()
        for p in cleaned {
            let key = p.name.lowercased()
            if seen.contains(key) {
                errorMessage = "Duplicate player name \"\(p.name)\". Give each player a unique name."
                return
            }
            seen.insert(key)
        }

        store.startNewGame(
            playersInput: cleaned,
            variant: selectedVariant,
            startingDealerIndex: startingDealerIndex
        )
    }
}

private struct MiniCardBadge: View {
    let label: String
    let color: Color
    let rotation: Double

    var body: some View {
        Text(label)
            .font(.headline.weight(.black))
            .foregroundStyle(.white)
            .frame(width: 36, height: 46)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: color.opacity(0.35), radius: 5, y: 3)
            .rotationEffect(.degrees(rotation))
    }
}
