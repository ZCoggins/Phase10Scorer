import SwiftUI
import UIKit

struct PhaseDefinition: Identifiable, Hashable {
    let number: Int
    let shortTitle: String
    let detail: String
    let example: String

    var id: Int { number }

    static let allPhases: [PhaseDefinition] = [
        PhaseDefinition(
            number: 1,
            shortTitle: "2 sets of 3",
            detail: "Two sets of 3 cards of the same number",
            example: "e.g., 4-4-4 & 9-9-9"
        ),
        PhaseDefinition(
            number: 2,
            shortTitle: "1 set of 3 + 1 run of 4",
            detail: "One set of 3 and one run of 4 sequential numbers",
            example: "e.g., 7-7-7 & 3-4-5-6"
        ),
        PhaseDefinition(
            number: 3,
            shortTitle: "1 set of 4 + 1 run of 4",
            detail: "One set of 4 and one run of 4 sequential numbers",
            example: "e.g., 2-2-2-2 & 8-9-10-11"
        ),
        PhaseDefinition(
            number: 4,
            shortTitle: "1 run of 7",
            detail: "One run of 7 cards in numerical sequence",
            example: "e.g., 2-3-4-5-6-7-8"
        ),
        PhaseDefinition(
            number: 5,
            shortTitle: "1 run of 8",
            detail: "One run of 8 cards in numerical sequence",
            example: "e.g., 4-5-6-7-8-9-10-11"
        ),
        PhaseDefinition(
            number: 6,
            shortTitle: "1 run of 9",
            detail: "One run of 9 cards in numerical sequence",
            example: "e.g., 1-2-3-4-5-6-7-8-9"
        ),
        PhaseDefinition(
            number: 7,
            shortTitle: "2 sets of 4",
            detail: "Two sets of 4 cards of the same number",
            example: "e.g., 5-5-5-5 & 11-11-11-11"
        ),
        PhaseDefinition(
            number: 8,
            shortTitle: "7 cards of one color",
            detail: "Seven cards all of the same color (any numbers)",
            example: "e.g., 7 Blue cards"
        ),
        PhaseDefinition(
            number: 9,
            shortTitle: "1 set of 5 + 1 set of 2",
            detail: "One set of 5 and one pair of 2",
            example: "e.g., 6-6-6-6-6 & 10-10"
        ),
        PhaseDefinition(
            number: 10,
            shortTitle: "1 set of 5 + 1 set of 3",
            detail: "One set of 5 and one set of 3",
            example: "e.g., 3-3-3-3-3 & 12-12-12"
        ),
    ]

    static func phase(number: Int) -> PhaseDefinition? {
        allPhases.first { $0.number == number }
    }
}

enum CardType: String, CaseIterable, Identifiable {
    case low
    case high
    case skip
    case wild

    var id: String { rawValue }

    var label: String {
        switch self {
        case .low: return "1–9"
        case .high: return "10–12"
        case .skip: return "Skip"
        case .wild: return "Wild"
        }
    }

    var points: Int {
        switch self {
        case .low: return 5
        case .high: return 10
        case .skip: return 15
        case .wild: return 25
        }
    }

    var tintColor: Color {
        switch self {
        case .low: return Color(red: 0.12, green: 0.53, blue: 0.90)
        case .high: return Color(red: 0.18, green: 0.62, blue: 0.36)
        case .skip: return Color(red: 0.90, green: 0.58, blue: 0.00)
        case .wild: return Color(red: 0.90, green: 0.22, blue: 0.21)
        }
    }
}

enum GameVariant: String, CaseIterable, Codable, Identifiable {
    case classic
    case choice
    case odd
    case even

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .classic: return "Classic (1–10)"
        case .choice: return "Choice Mode"
        case .odd: return "Quick — Odd Phases"
        case .even: return "Quick — Even Phases"
        }
    }

    var shortName: String {
        switch self {
        case .classic: return "Classic"
        case .choice: return "Choice"
        case .odd: return "Odd Only"
        case .even: return "Even Only"
        }
    }

    var summary: String {
        switch self {
        case .classic:
            return "Complete all 10 phases in official order from Phase 1 to 10."
        case .choice:
            return "Complete all 10 phases in any order you choose each round."
        case .odd:
            return "Faster 5-phase game playing Phases 1, 3, 5, 7, and 9."
        case .even:
            return "Faster 5-phase game playing Phases 2, 4, 6, 8, and 10."
        }
    }

    var sequence: [Int] {
        switch self {
        case .classic, .choice: return [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
        case .odd: return [1, 3, 5, 7, 9]
        case .even: return [2, 4, 6, 8, 10]
        }
    }

    var isFreeOrder: Bool {
        self == .choice
    }
}

enum PlayerColor: String, CaseIterable, Codable, Identifiable {
    case red
    case blue
    case green
    case amber
    case purple
    case teal
    case pink
    case indigo

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .red: return Color(red: 0.90, green: 0.22, blue: 0.21)
        case .blue: return Color(red: 0.12, green: 0.53, blue: 0.90)
        case .green: return Color(red: 0.18, green: 0.62, blue: 0.36)
        case .amber: return Color(red: 0.90, green: 0.58, blue: 0.00)
        case .purple: return Color(red: 0.49, green: 0.34, blue: 0.76)
        case .teal: return Color(red: 0.00, green: 0.54, blue: 0.48)
        case .pink: return Color(red: 0.85, green: 0.11, blue: 0.38)
        case .indigo: return Color(red: 0.22, green: 0.29, blue: 0.67)
        }
    }

    var displayName: String {
        switch self {
        case .red: return "Red"
        case .blue: return "Blue"
        case .green: return "Green"
        case .amber: return "Gold"
        case .purple: return "Purple"
        case .teal: return "Teal"
        case .pink: return "Pink"
        case .indigo: return "Indigo"
        }
    }

    var uiColor: UIColor {
        switch self {
        case .red: return UIColor(red: 0.90, green: 0.22, blue: 0.21, alpha: 1)
        case .blue: return UIColor(red: 0.12, green: 0.53, blue: 0.90, alpha: 1)
        case .green: return UIColor(red: 0.18, green: 0.62, blue: 0.36, alpha: 1)
        case .amber: return UIColor(red: 0.90, green: 0.58, blue: 0.00, alpha: 1)
        case .purple: return UIColor(red: 0.49, green: 0.34, blue: 0.76, alpha: 1)
        case .teal: return UIColor(red: 0.00, green: 0.54, blue: 0.48, alpha: 1)
        case .pink: return UIColor(red: 0.85, green: 0.11, blue: 0.38, alpha: 1)
        case .indigo: return UIColor(red: 0.22, green: 0.29, blue: 0.67, alpha: 1)
        }
    }

    /// Colored swatch rendered with `.alwaysOriginal` so iOS native `Menu` items keep their real color.
    var menuSwatchImage: UIImage {
        let size = CGSize(width: 20, height: 20)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            let rect = CGRect(x: 2, y: 2, width: 16, height: 16)
            ctx.cgContext.setFillColor(uiColor.cgColor)
            ctx.cgContext.fillEllipse(in: rect)
            ctx.cgContext.setStrokeColor(UIColor.black.withAlphaComponent(0.18).cgColor)
            ctx.cgContext.setLineWidth(1)
            ctx.cgContext.strokeEllipse(in: rect)
        }
        return img.withRenderingMode(.alwaysOriginal)
    }

    func next() -> PlayerColor {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .red }
        return all[(idx + 1) % all.count]
    }
}

struct PlayerColorMenu<Label: View>: View {
    let selected: PlayerColor
    let onSelect: (PlayerColor) -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Menu {
            ForEach(PlayerColor.allCases) { option in
                Button {
                    onSelect(option)
                } label: {
                    HStack {
                        Text(option == selected ? "\(option.displayName) ✓" : option.displayName)
                        Image(uiImage: option.menuSwatchImage)
                    }
                }
            }
        } label: {
            label()
        }
    }
}
