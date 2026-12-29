import SwiftUI

struct ScoreSheetView: View {
    let game: ActiveGame
    let computed: ComputedGameState
    let onScoreRound: () -> Void
    let onEditRound: (Int) -> Void

    private let roundColWidth: CGFloat = 56
    private let playerColWidth: CGFloat = 94

    var body: some View {
        if computed.computedRounds.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "list.bullet.rectangle.portrait")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("No Rounds Scored Yet")
                    .font(.headline)
                Text("Play your first hand, then tap Score Round 1 to track points and phase progress.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                Button("Score Round 1", action: onScoreRound)
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("Tap any round row to edit scores or phase completions.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)

                ScrollView(.horizontal, showsIndicators: true) {
                    VStack(spacing: 0) {
                        // Header Row
                        HStack(spacing: 0) {
                            Text("Rnd")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                                .frame(width: roundColWidth, alignment: .leading)
                                .padding(.leading, 12)

                            ForEach(game.players) { player in
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(player.color.color)
                                        .frame(width: 8, height: 8)
                                    Text(player.name)
                                        .font(.caption.weight(.bold))
                                        .lineLimit(1)
                                }
                                .frame(width: playerColWidth, alignment: .leading)
                                .padding(.horizontal, 6)
                            }
                        }
                        .padding(.vertical, 10)
                        .background(Color(.tertiarySystemGroupedBackground))

                        Divider()

                        // Round Rows
                        ForEach(computed.computedRounds) { row in
                            Button {
                                onEditRound(row.roundIndex)
                            } label: {
                                HStack(spacing: 0) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("R\(row.roundNumber)\(row.isTiebreaker ? " ⚡" : "")")
                                            .font(.subheadline.weight(.bold).monospacedDigit())
                                            .foregroundStyle(.primary)
                                        Text(row.dealerName)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                    .frame(width: roundColWidth, alignment: .leading)
                                    .padding(.leading, 12)

                                    ForEach(game.players) { player in
                                        if let cell = row.cells[player.id] {
                                            VStack(alignment: .leading, spacing: 2) {
                                                HStack(spacing: 4) {
                                                    Text(cell.wentOut ? "0 ★" : "+\(cell.points)")
                                                        .font(.subheadline.weight(.bold).monospacedDigit())
                                                        .foregroundStyle(cell.wentOut ? .green : .primary)

                                                    if let pNum = cell.completedPhaseNumber {
                                                        Text("P\(pNum)")
                                                            .font(.caption2.weight(.heavy))
                                                            .padding(.horizontal, 5)
                                                            .padding(.vertical, 1)
                                                            .background(Color.green.opacity(0.16), in: Capsule())
                                                            .foregroundStyle(.green)
                                                    }
                                                }
                                                Text("\(cell.cumulativeScore)")
                                                    .font(.caption2.monospacedDigit())
                                                    .foregroundStyle(.secondary)
                                            }
                                            .frame(width: playerColWidth, alignment: .leading)
                                            .padding(.horizontal, 6)
                                        }
                                    }
                                }
                                .padding(.vertical, 10)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Divider()
                        }

                        // Totals Footer
                        HStack(spacing: 0) {
                            Text("Total")
                                .font(.caption.weight(.heavy))
                                .frame(width: roundColWidth, alignment: .leading)
                                .padding(.leading, 12)

                            ForEach(game.players) { player in
                                if let st = computed.statsById[player.id] {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(st.totalScore) pts")
                                            .font(.subheadline.weight(.heavy).monospacedDigit())
                                        Text(
                                            st.finishedAllPhases
                                                ? "Done ✓"
                                                : (computed.variant.isFreeOrder
                                                    ? "\(st.completedPhases.count)/\(computed.totalPhases)"
                                                    : "On P\(st.currentPhaseNumber ?? 1)")
                                        )
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    }
                                    .frame(width: playerColWidth, alignment: .leading)
                                    .padding(.horizontal, 6)
                                }
                            }
                        }
                        .padding(.vertical, 12)
                        .background(Color(.tertiarySystemGroupedBackground))
                    }
                    .frame(minWidth: roundColWidth + CGFloat(game.players.count) * playerColWidth + 16)
                }
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }
}
