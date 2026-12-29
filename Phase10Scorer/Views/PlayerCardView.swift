import SwiftUI

struct PlayerCardView: View {
    let stats: PlayerGameStats
    let variant: GameVariant
    let totalPhases: Int
    let isDealer: Bool
    let isLeader: Bool
    let onChangeColor: (PlayerColor) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top Row: Avatar, Name, Rank, Dealer, Total Score
            HStack(alignment: .top, spacing: 12) {
                // Avatar (tap to choose color)
                PlayerColorMenu(selected: stats.player.color, onSelect: onChangeColor) {
                    Text(stats.player.initials)
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(
                            stats.player.color.color.gradient,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Choose color for \(stats.player.name)")

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(stats.player.name)
                            .font(.headline.weight(.bold))
                            .lineLimit(1)

                        if isDealer {
                            Text("DEALER")
                                .font(.caption2.weight(.heavy))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.18), in: Capsule())
                                .foregroundStyle(.orange)
                        }
                    }

                    HStack(spacing: 6) {
                        Text("#\(stats.rank)")
                            .font(.caption.weight(.bold).monospacedDigit())
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(
                                stats.rank == 1
                                    ? Color.yellow.opacity(0.24)
                                    : Color(.tertiarySystemFill),
                                in: Capsule()
                            )
                            .foregroundStyle(stats.rank == 1 ? Color.orange : Color.secondary)

                        Text("Seat \(stats.player.seatIndex + 1)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if stats.roundsWentOut > 0 {
                            Text("• Out ×\(stats.roundsWentOut)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer(minLength: 4)

                // Score column
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(stats.totalScore)")
                            .font(.title2.weight(.heavy).monospacedDigit())
                        Text("pts")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    if let lastPts = stats.lastRoundPoints {
                        let phaseNote = stats.lastRoundCompletedPhase.map { " • P\($0) ✓" } ?? ""
                        let label = lastPts == 0 ? "0 ★\(phaseNote)" : "+\(lastPts)\(phaseNote)"
                        Text("Last: \(label)")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(lastPts == 0 ? .green : .secondary)
                    } else {
                        Text("No rounds yet")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            // Current Phase Requirement Box
            currentPhaseBox

            // Phase Progress Track
            phaseProgressTrack
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    isLeader ? stats.player.color.color.opacity(0.55) : Color(.separator).opacity(0.35),
                    lineWidth: isLeader ? 1.5 : 0.75
                )
        )
        .overlay(alignment: .top) {
            // Color accent stripe along top
            Capsule()
                .fill(stats.player.color.color)
                .frame(height: 3.5)
                .padding(.horizontal, 18)
        }
    }

    @ViewBuilder
    private var currentPhaseBox: some View {
        if stats.finishedAllPhases {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ALL \(totalPhases) PHASES COMPLETE")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.green)
                    if let rnd = stats.finishedRoundNumber {
                        Text("Finished in Round \(rnd)")
                            .font(.subheadline.weight(.bold))
                    }
                }
                Spacer()
                Image(systemName: "checkmark.seal.fill")
                    .font(.title3)
                    .foregroundStyle(.green)
            }
            .padding(11)
            .background(Color.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else if variant.isFreeOrder {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text("CHOICE MODE")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(stats.completedPhases.count)/\(totalPhases) done")
                        .font(.caption2.weight(.bold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                if let nextSuggested = stats.remainingPhases.first.flatMap(PhaseDefinition.phase(number:)) {
                    Text("Any remaining (e.g., P\(nextSuggested.number): \(nextSuggested.shortTitle))")
                        .font(.subheadline.weight(.semibold))
                } else {
                    Text("Pick any remaining phase")
                        .font(.subheadline.weight(.semibold))
                }
            }
            .padding(11)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else if let currentNum = stats.currentPhaseNumber,
                  let phaseDef = PhaseDefinition.phase(number: currentNum) {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text("PHASE \(phaseDef.number)")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(stats.player.color.color)
                    Spacer()
                    Text("\(stats.completedPhases.count)/\(totalPhases) completed")
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Text(phaseDef.shortTitle)
                    .font(.body.weight(.bold))
            }
            .padding(11)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var phaseProgressTrack: some View {
        HStack(spacing: 4) {
            ForEach(variant.sequence, id: \.self) { phaseNum in
                let isDone = stats.completedPhases.contains(phaseNum)
                let isCurrent = !variant.isFreeOrder && !stats.finishedAllPhases && stats.currentPhaseNumber == phaseNum

                Text(isDone ? "✓" : "\(phaseNum)")
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .frame(maxWidth: .infinity)
                    .frame(height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(
                                isDone
                                    ? stats.player.color.color
                                    : (isCurrent ? Color(.secondarySystemGroupedBackground) : Color(.tertiarySystemFill))
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(
                                isCurrent ? stats.player.color.color : Color.clear,
                                lineWidth: 1.8
                            )
                    )
                    .foregroundStyle(isDone ? .white : (isCurrent ? .primary : .secondary))
            }
        }
    }
}
