import SwiftUI

struct PhaseReferenceSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Official 10 Phases") {
                    ForEach(PhaseDefinition.allPhases) { phase in
                        HStack(spacing: 12) {
                            Text("\(phase.number)")
                                .font(.subheadline.weight(.heavy).monospacedDigit())
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 30, height: 30)
                                .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(phase.shortTitle)
                                    .font(.body.weight(.semibold))
                                Text(phase.example)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("Remaining Hand Card Values") {
                    HStack {
                        Label("Going Out (Empty Hand)", systemImage: "star.fill")
                            .foregroundStyle(.green)
                        Spacer()
                        Text("0 pts")
                            .font(.subheadline.weight(.bold).monospacedDigit())
                            .foregroundStyle(.green)
                    }

                    ForEach(CardType.allCases) { card in
                        HStack {
                            HStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(card.tintColor)
                                    .frame(width: 6, height: 22)
                                Text(card.label)
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                            Text("\(card.points) pts")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Winning & Tie-Breaker Rules") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("**Advancing:** Only players who complete their phase move to the next phase. Others try the same phase again next hand.")
                        Text("**Winning:** First player to complete Phase 10 wins. If multiple players complete Phase 10 in the same hand, the player with the **lowest total score** wins.")
                        Text("**Tie-Breaker:** If tied on Phase 10 with the same lowest score, tied players replay Phase 10 and the first to go out wins.")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Phase 10 Reference")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
