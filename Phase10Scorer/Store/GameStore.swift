import Foundation
import Observation

@Observable
final class GameStore {
    private static let activeGameKey = "phase10_ios_active_game_v1"
    private static let historyKey = "phase10_ios_history_v1"
    private static let sortModeKey = "phase10_ios_sort_mode_v1"
    private static let entryModeKey = "phase10_ios_entry_mode_v1"

    var activeGame: ActiveGame? {
        didSet { persistActiveGame() }
    }

    var history: [GameHistoryEntry] = [] {
        didSet { persistHistory() }
    }

    var sortMode: PlayerSortMode = .rank {
        didSet { UserDefaults.standard.set(sortMode.rawValue, forKey: Self.sortModeKey) }
    }

    var entryMode: ScoreEntryMode = .calculator {
        didSet { UserDefaults.standard.set(entryMode.rawValue, forKey: Self.entryModeKey) }
    }

    /// Triggers winner celebration sheet when a newly completed game crowns a winner.
    var shouldPresentWinnerSheet: Bool = false

    init() {
        loadPersistedState()
    }

    var computedState: ComputedGameState? {
        guard let game = activeGame else { return nil }
        return Self.computeState(for: game)
    }

    // MARK: - Game Lifecycle

    func startNewGame(
        playersInput: [(name: String, color: PlayerColor)],
        variant: GameVariant,
        startingDealerIndex: Int
    ) {
        let players = playersInput.enumerated().map { idx, item in
            let trimmed = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            return Player(
                name: trimmed.isEmpty ? "Player \(idx + 1)" : trimmed,
                color: item.color,
                seatIndex: idx
            )
        }
        let safeDealer = (0..<players.count).contains(startingDealerIndex) ? startingDealerIndex : 0
        shouldPresentWinnerSheet = false
        activeGame = ActiveGame(
            variant: variant,
            players: players,
            startingDealerIndex: safeDealer
        )
    }

    func startRematch(players: [(name: String, color: PlayerColor)], variant: GameVariant) {
        let randomDealer = players.isEmpty ? 0 : Int.random(in: 0..<players.count)
        startNewGame(playersInput: players, variant: variant, startingDealerIndex: randomDealer)
    }

    func endActiveGame() {
        shouldPresentWinnerSheet = false
        activeGame = nil
    }

    func rotateDealerManually() {
        guard var game = activeGame, !game.players.isEmpty else { return }
        let current = Self.computeState(for: game).currentDealerIndex
        game.dealerOverrideIndex = (current + 1) % game.players.count
        game.updatedAt = Date()
        activeGame = game
    }

    func updatePlayerColor(playerID: UUID, color: PlayerColor) {
        guard var game = activeGame,
              let idx = game.players.firstIndex(where: { $0.id == playerID }) else { return }
        game.players[idx].color = color
        game.updatedAt = Date()
        activeGame = game
    }

    // MARK: - Round Mutations

    func addRound(entries: [UUID: RoundEntry], isTiebreaker: Bool = false) {
        guard var game = activeGame else { return }
        let beforeState = Self.computeState(for: game)
        let wasWinner = beforeState.outcome.state == .winner

        let record = RoundRecord(
            dealerIndex: beforeState.currentDealerIndex,
            isTiebreaker: isTiebreaker,
            entries: sanitizeEntries(entries)
        )
        game.rounds.append(record)
        game.dealerOverrideIndex = nil
        game.updatedAt = Date()

        let afterState = Self.computeState(for: game)
        if afterState.outcome.state == .winner {
            archiveToHistory(game: game, computed: afterState)
            game.archivedToHistory = true
        }

        activeGame = game

        if afterState.outcome.state == .winner && !wasWinner {
            shouldPresentWinnerSheet = true
        }
    }

    func updateRound(at index: Int, entries: [UUID: RoundEntry]) {
        guard var game = activeGame, game.rounds.indices.contains(index) else { return }
        let wasWinner = Self.computeState(for: game).outcome.state == .winner

        game.rounds[index].entries = sanitizeEntries(entries)
        game.updatedAt = Date()

        let afterState = Self.computeState(for: game)
        if afterState.outcome.state == .winner {
            archiveToHistory(game: game, computed: afterState)
            game.archivedToHistory = true
        }

        activeGame = game

        if afterState.outcome.state == .winner && !wasWinner {
            shouldPresentWinnerSheet = true
        }
    }

    func undoLastRound() {
        guard var game = activeGame, !game.rounds.isEmpty else { return }
        game.rounds.removeLast()
        game.dealerOverrideIndex = nil
        game.updatedAt = Date()
        activeGame = game
    }

    func deleteHistory(at offsets: IndexSet) {
        for idx in offsets.sorted(by: >) {
            if history.indices.contains(idx) {
                history.remove(at: idx)
            }
        }
    }

    func deleteHistory(id: UUID) {
        history.removeAll { $0.id == id }
    }

    // MARK: - Pure Computation Engine

    static func computeStateBeforeRound(for game: ActiveGame, roundIndex: Int) -> ComputedGameState {
        var sliced = game
        let clamped = min(max(0, roundIndex), game.rounds.count)
        sliced.rounds = Array(game.rounds.prefix(clamped))
        return computeState(for: sliced)
    }

    static func computeState(for game: ActiveGame) -> ComputedGameState {
        let variant = game.variant
        let sequence = variant.sequence
        let totalPhases = sequence.count

        var statsById: [UUID: PlayerGameStats] = [:]
        for player in game.players {
            statsById[player.id] = PlayerGameStats(
                player: player,
                currentPhaseNumber: variant.isFreeOrder ? nil : sequence.first,
                remainingPhases: sequence
            )
        }

        var computedRounds: [ComputedRoundRow] = []

        for (roundIdx, round) in game.rounds.enumerated() {
            let roundNumber = roundIdx + 1
            let dealerIdx = game.players.isEmpty
                ? 0
                : (round.dealerIndex >= 0 ? round.dealerIndex % game.players.count : 0)
            let dealerName = game.players.indices.contains(dealerIdx) ? game.players[dealerIdx].name : "—"

            var cells: [UUID: ComputedRoundCell] = [:]

            for player in game.players {
                guard var st = statsById[player.id] else { continue }
                let raw = round.entries[player.id] ?? RoundEntry()
                let points = max(0, raw.points)
                let wentOut = raw.wentOut
                var completedPhaseNumber: Int? = nil

                if raw.completedPhase && !st.finishedAllPhases {
                    if variant.isFreeOrder {
                        if let chosen = raw.phaseCompletedNumber, st.remainingPhases.contains(chosen) {
                            completedPhaseNumber = chosen
                        } else {
                            completedPhaseNumber = st.remainingPhases.first
                        }
                    } else {
                        completedPhaseNumber = st.currentPhaseNumber
                    }

                    if let doneNum = completedPhaseNumber {
                        st.completedPhases.append(doneNum)
                        st.remainingPhases.removeAll { $0 == doneNum }
                        st.roundsCompletedPhase += 1

                        if st.remainingPhases.isEmpty {
                            st.finishedAllPhases = true
                            st.currentPhaseNumber = nil
                            st.finishedRoundNumber = roundNumber
                        } else if !variant.isFreeOrder {
                            st.currentPhaseNumber = st.remainingPhases.first
                        }
                    }
                } else if !st.finishedAllPhases {
                    st.roundsFailedPhase += 1
                } else if raw.completedPhase && st.finishedAllPhases {
                    completedPhaseNumber = sequence.last
                }

                st.totalScore += points
                if wentOut { st.roundsWentOut += 1 }
                st.lastRoundPoints = points
                st.lastRoundCompletedPhase = completedPhaseNumber
                if points > st.highestRoundPoints {
                    st.highestRoundPoints = points
                }

                statsById[player.id] = st

                cells[player.id] = ComputedRoundCell(
                    points: points,
                    cumulativeScore: st.totalScore,
                    wentOut: wentOut,
                    completedPhase: completedPhaseNumber != nil,
                    completedPhaseNumber: completedPhaseNumber
                )
            }

            computedRounds.append(
                ComputedRoundRow(
                    id: round.id,
                    roundIndex: roundIdx,
                    roundNumber: roundNumber,
                    dealerIndex: dealerIdx,
                    dealerName: dealerName,
                    isTiebreaker: round.isTiebreaker,
                    cells: cells
                )
            )
        }

        let seatingOrder = game.players.compactMap { statsById[$0.id] }
        var sortedByRank = seatingOrder.sorted { a, b in
            if a.finishedAllPhases != b.finishedAllPhases {
                return a.finishedAllPhases && !b.finishedAllPhases
            }
            if a.completedPhases.count != b.completedPhases.count {
                return a.completedPhases.count > b.completedPhases.count
            }
            if a.totalScore != b.totalScore {
                return a.totalScore < b.totalScore
            }
            return a.player.seatIndex < b.player.seatIndex
        }

        for idx in sortedByRank.indices {
            if idx == 0 {
                sortedByRank[idx].rank = 1
            } else {
                let prev = sortedByRank[idx - 1]
                let cur = sortedByRank[idx]
                let isTie = cur.finishedAllPhases == prev.finishedAllPhases &&
                    cur.completedPhases.count == prev.completedPhases.count &&
                    cur.totalScore == prev.totalScore
                sortedByRank[idx].rank = isTie ? prev.rank : idx + 1
            }
            statsById[sortedByRank[idx].id] = sortedByRank[idx]
        }

        let refreshedSeating = game.players.compactMap { statsById[$0.id] }

        // Win & tiebreaker detection
        let finishers = sortedByRank.filter { $0.finishedAllPhases }
        let outcome: GameOutcome
        if !finishers.isEmpty {
            let minScore = finishers.map(\.totalScore).min() ?? 0
            let topFinishers = finishers.filter { $0.totalScore == minScore }
            if topFinishers.count == 1 {
                outcome = GameOutcome(
                    state: .winner,
                    winners: topFinishers,
                    tiedLeaders: [],
                    finishersCount: finishers.count
                )
            } else {
                outcome = GameOutcome(
                    state: .tiebreaker,
                    winners: [],
                    tiedLeaders: topFinishers,
                    finishersCount: finishers.count
                )
            }
        } else {
            outcome = GameOutcome(
                state: .active,
                winners: [],
                tiedLeaders: [],
                finishersCount: 0
            )
        }

        let defaultDealer = game.players.isEmpty
            ? 0
            : (game.startingDealerIndex + game.rounds.count) % game.players.count
        let currentDealerIndex: Int
        if let override = game.dealerOverrideIndex, !game.players.isEmpty {
            currentDealerIndex = override % game.players.count
        } else {
            currentDealerIndex = defaultDealer
        }

        let currentDealer = game.players.indices.contains(currentDealerIndex)
            ? game.players[currentDealerIndex]
            : nil

        return ComputedGameState(
            variant: variant,
            totalPhases: totalPhases,
            nextRoundNumber: game.rounds.count + 1,
            currentDealerIndex: currentDealerIndex,
            currentDealer: currentDealer,
            statsById: statsById,
            sortedByRank: sortedByRank,
            seatingOrder: refreshedSeating,
            computedRounds: computedRounds,
            outcome: outcome
        )
    }

    // MARK: - Helpers & Persistence

    private func sanitizeEntries(_ entries: [UUID: RoundEntry]) -> [UUID: RoundEntry] {
        var result: [UUID: RoundEntry] = [:]
        for (pid, entry) in entries {
            result[pid] = RoundEntry(
                points: max(0, entry.points),
                completedPhase: entry.completedPhase,
                phaseCompletedNumber: entry.completedPhase ? entry.phaseCompletedNumber : nil,
                wentOut: entry.wentOut,
                cards: entry.cards
            )
        }
        return result
    }

    private func archiveToHistory(game: ActiveGame, computed: ComputedGameState) {
        let winnerNames = computed.outcome.winners.map(\.player.name)
        let entry = GameHistoryEntry(
            id: game.id,
            completedAt: Date(),
            variant: game.variant,
            roundsPlayed: game.rounds.count,
            players: computed.sortedByRank.map { st in
                HistoryPlayerSummary(
                    name: st.player.name,
                    color: st.player.color,
                    rank: st.rank,
                    totalScore: st.totalScore,
                    phasesCompleted: st.completedPhases.count,
                    totalPhases: computed.totalPhases,
                    finishedAllPhases: st.finishedAllPhases
                )
            },
            winnerNames: winnerNames.isEmpty
                ? computed.sortedByRank.filter { $0.rank == 1 }.map(\.player.name)
                : winnerNames
        )

        if let existingIdx = history.firstIndex(where: { $0.id == game.id }) {
            history[existingIdx] = entry
        } else {
            history.insert(entry, at: 0)
        }
        if history.count > 50 {
            history = Array(history.prefix(50))
        }
    }

    private func loadPersistedState() {
        let decoder = JSONDecoder()

        if let data = UserDefaults.standard.data(forKey: Self.activeGameKey),
           let decoded = try? decoder.decode(ActiveGame.self, from: data) {
            activeGame = decoded
        }

        if let data = UserDefaults.standard.data(forKey: Self.historyKey),
           let decoded = try? decoder.decode([GameHistoryEntry].self, from: data) {
            history = decoded
        }

        if let rawSort = UserDefaults.standard.string(forKey: Self.sortModeKey),
           let parsed = PlayerSortMode(rawValue: rawSort) {
            sortMode = parsed
        }

        if let rawEntry = UserDefaults.standard.string(forKey: Self.entryModeKey),
           let parsed = ScoreEntryMode(rawValue: rawEntry) {
            entryMode = parsed
        }
    }

    private func persistActiveGame() {
        guard let activeGame else {
            UserDefaults.standard.removeObject(forKey: Self.activeGameKey)
            return
        }
        if let data = try? JSONEncoder().encode(activeGame) {
            UserDefaults.standard.set(data, forKey: Self.activeGameKey)
        }
    }

    private func persistHistory() {
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: Self.historyKey)
        }
    }
}
