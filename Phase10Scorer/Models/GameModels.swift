import Foundation

struct Player: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var color: PlayerColor
    var seatIndex: Int

    var initials: String {
        let parts = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: " ")
            .map(String.init)
        if parts.isEmpty { return "?" }
        if parts.count == 1 {
            return String(parts[0].prefix(2)).uppercased()
        }
        let first = parts[0].prefix(1)
        let last = parts[parts.count - 1].prefix(1)
        return "\(first)\(last)".uppercased()
    }
}

struct CardBreakdown: Codable, Hashable {
    var low: Int = 0
    var high: Int = 0
    var skip: Int = 0
    var wild: Int = 0

    var totalPoints: Int {
        (low * 5) + (high * 10) + (skip * 15) + (wild * 25)
    }

    var totalCards: Int {
        low + high + skip + wild
    }

    mutating func clear() {
        low = 0
        high = 0
        skip = 0
        wild = 0
    }

    func count(for type: CardType) -> Int {
        switch type {
        case .low: return low
        case .high: return high
        case .skip: return skip
        case .wild: return wild
        }
    }

    mutating func adjust(_ type: CardType, by delta: Int) {
        switch type {
        case .low: low = max(0, low + delta)
        case .high: high = max(0, high + delta)
        case .skip: skip = max(0, skip + delta)
        case .wild: wild = max(0, wild + delta)
        }
    }
}

struct RoundEntry: Codable, Hashable {
    var points: Int = 0
    var completedPhase: Bool = false
    var phaseCompletedNumber: Int? = nil
    var wentOut: Bool = false
    var cards: CardBreakdown = CardBreakdown()
}

struct RoundRecord: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var dealerIndex: Int
    var isTiebreaker: Bool = false
    var createdAt: Date = Date()
    var entries: [UUID: RoundEntry]
}

struct ActiveGame: Identifiable, Codable {
    var id: UUID = UUID()
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var variant: GameVariant
    var players: [Player]
    var startingDealerIndex: Int
    var dealerOverrideIndex: Int? = nil
    var rounds: [RoundRecord] = []
    var archivedToHistory: Bool = false
}

struct HistoryPlayerSummary: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var color: PlayerColor
    var rank: Int
    var totalScore: Int
    var phasesCompleted: Int
    var totalPhases: Int
    var finishedAllPhases: Bool
}

struct GameHistoryEntry: Identifiable, Codable, Hashable {
    var id: UUID
    var completedAt: Date
    var variant: GameVariant
    var roundsPlayed: Int
    var players: [HistoryPlayerSummary]
    var winnerNames: [String]
}

// MARK: - Derived / Computed Game State

struct PlayerGameStats: Identifiable {
    var id: UUID { player.id }
    let player: Player
    var totalScore: Int = 0
    var completedPhases: [Int] = []
    var currentPhaseNumber: Int?
    var remainingPhases: [Int]
    var finishedAllPhases: Bool = false
    var finishedRoundNumber: Int? = nil
    var roundsWentOut: Int = 0
    var roundsCompletedPhase: Int = 0
    var roundsFailedPhase: Int = 0
    var lastRoundPoints: Int? = nil
    var lastRoundCompletedPhase: Int? = nil
    var highestRoundPoints: Int = 0
    var rank: Int = 1
}

struct ComputedRoundCell {
    let points: Int
    let cumulativeScore: Int
    let wentOut: Bool
    let completedPhase: Bool
    let completedPhaseNumber: Int?
}

struct ComputedRoundRow: Identifiable {
    let id: UUID
    let roundIndex: Int
    let roundNumber: Int
    let dealerIndex: Int
    let dealerName: String
    let isTiebreaker: Bool
    let cells: [UUID: ComputedRoundCell]
}

enum GameOutcomeState: Equatable {
    case active
    case winner
    case tiebreaker
}

struct GameOutcome {
    let state: GameOutcomeState
    let winners: [PlayerGameStats]
    let tiedLeaders: [PlayerGameStats]
    let finishersCount: Int
}

struct ComputedGameState {
    let variant: GameVariant
    let totalPhases: Int
    let nextRoundNumber: Int
    let currentDealerIndex: Int
    let currentDealer: Player?
    let statsById: [UUID: PlayerGameStats]
    let sortedByRank: [PlayerGameStats]
    let seatingOrder: [PlayerGameStats]
    let computedRounds: [ComputedRoundRow]
    let outcome: GameOutcome
}

enum PlayerSortMode: String, Codable, CaseIterable {
    case rank
    case seating

    var label: String {
        switch self {
        case .rank: return "By Rank"
        case .seating: return "Seating"
        }
    }
}

enum ScoreEntryMode: String, Codable, CaseIterable {
    case calculator
    case direct

    var label: String {
        switch self {
        case .calculator: return "Card Counter"
        case .direct: return "Direct Points"
        }
    }
}
