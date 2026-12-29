import SwiftUI

struct WinnerSheet: View {
    @Environment(\.dismiss) private var dismiss

    let game: ActiveGame
    let computed: ComputedGameState
    let onReviewScoreSheet: () -> Void
    let onRematch: () -> Void
    let onNewSetup: () -> Void

    private var winner: PlayerGameStats? {
        computed.outcome.winners.first ?? computed.sortedByRank.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let winner {
                        VStack(spacing: 6) {
                            Text("🏆")
                                .font(.system(size: 56))
                            Text("\(winner.player.name) Wins!")
                                .font(.title.weight(.black))
                            Text("\(winner.totalScore) total points across \(game.rounds.count) \(game.rounds.count == 1 ? "round" : "rounds") • \(computed.variant.displayName)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 8)
                    }

                    // Final Standings Podium
                    VStack(alignment: .leading, spacing: 8) {
                        Text("FINAL STANDINGS")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 4)

                        VStack(spacing: 8) {
                            ForEach(computed.sortedByRank) { st in
                                HStack(spacing: 12) {
                                    Text("#\(st.rank)")
                                        .font(.headline.weight(.heavy).monospacedDigit())
                                        .foregroundStyle(st.rank == 1 ? .green : .secondary)
                                        .frame(width: 28, alignment: .leading)

                                    Circle()
                                        .fill(st.player.color.color)
                                        .frame(width: 10, height: 10)

                                    Text(st.player.name)
                                        .font(.body.weight(.bold))

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: 1) {
                                        Text("\(st.totalScore) pts")
                                            .font(.body.weight(.heavy).monospacedDigit())
                                        Text(
                                            st.finishedAllPhases
                                                ? "All \(computed.totalPhases) phases ✓"
                                                : "\(st.completedPhases.count)/\(computed.totalPhases) phases"
                                        )
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(12)
                                .background(
                                    st.rank == 1
                                        ? Color.green.opacity(0.14)
                                        : Color(.secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                            }
                        }
                    }

                    // Game Highlights
                    if let mostOuts = computed.seatingOrder.max(by: { $0.roundsWentOut < $1.roundsWentOut }),
                       let lowestTotal = computed.seatingOrder.min(by: { $0.totalScore < $1.totalScore }),
                       let biggestHand = computed.seatingOrder.max(by: { $0.highestRoundPoints < $1.highestRoundPoints }) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("GAME HIGHLIGHTS")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                HighlightTile(
                                    title: "Most Hands Won",
                                    value: "\(mostOuts.player.name) (\(mostOuts.roundsWentOut))"
                                )
                                HighlightTile(
                                    title: "Lowest Score",
                                    value: "\(lowestTotal.player.name) (\(lowestTotal.totalScore))"
                                )
                                HighlightTile(
                                    title: "Biggest Hand",
                                    value: "\(biggestHand.player.name) (\(biggestHand.highestRoundPoints))"
                                )
                                HighlightTile(
                                    title: "Rounds Played",
                                    value: "\(game.rounds.count)"
                                )
                            }
                        }
                    }

                    // Actions
                    VStack(spacing: 10) {
                        Button {
                            onRematch()
                        } label: {
                            Label("Play Again (Same Players)", systemImage: "arrow.clockwise")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                        }
                        .buttonStyle(.borderedProminent)

                        HStack(spacing: 10) {
                            Button("Score Sheet", action: onReviewScoreSheet)
                                .buttonStyle(.bordered)
                                .frame(maxWidth: .infinity)

                            Button("New Setup", action: onNewSetup)
                                .buttonStyle(.bordered)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(18)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Game Complete")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct HighlightTile: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
