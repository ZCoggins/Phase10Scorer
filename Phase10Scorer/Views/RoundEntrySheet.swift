import SwiftUI

struct RoundEntrySheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let game: ActiveGame
    let editIndex: Int?
    let isTiebreaker: Bool

    @State private var entries: [UUID: RoundEntry] = [:]
    @State private var enteredPlayerIDs: Set<UUID> = []
    @State private var directTextByPlayer: [UUID: String] = [:]
    @State private var hapticCounter: Int = 0

    private var preState: ComputedGameState {
        if let editIndex {
            return GameStore.computeStateBeforeRound(for: game, roundIndex: editIndex)
        }
        return GameStore.computeState(for: game)
    }

    private var missingPlayers: [PlayerGameStats] {
        preState.seatingOrder.filter { !enteredPlayerIDs.contains($0.id) }
    }

    private var allScoresEntered: Bool {
        !preState.seatingOrder.isEmpty && missingPlayers.isEmpty
    }

    private var missingSummaryText: String {
        let names = missingPlayers.map(\.player.name)
        if names.count == 1 {
            return "Enter a score for \(names[0]) to save"
        } else if names.count <= 3 {
            return "Enter scores for \(names.joined(separator: ", "))"
        } else {
            let shown = names.prefix(2).joined(separator: ", ")
            return "Enter scores for \(shown) +\(names.count - 2) more"
        }
    }

    private var roundNumber: Int {
        if let editIndex { return editIndex + 1 }
        return preState.nextRoundNumber
    }

    private var navTitle: String {
        if editIndex != nil {
            return "Edit Round \(roundNumber)"
        }
        return isTiebreaker ? "Tiebreaker (R\(roundNumber))" : "Score Round \(roundNumber)"
    }

    private var summaryLine: String {
        let outPlayer = preState.seatingOrder.first { entries[$0.id]?.wentOut == true }?.player.name
        let doneCount = preState.seatingOrder.filter { entries[$0.id]?.completedPhase == true }.count
        let outPart = outPlayer.map { "★ \($0) went out" } ?? "No one went out yet"
        return "\(outPart) • \(doneCount)/\(preState.seatingOrder.count) completed phase"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Mode Picker & Card Key Strip
                VStack(spacing: 8) {
                    Picker("Entry Mode", selection: Binding(
                        get: { store.entryMode },
                        set: { store.entryMode = $0 }
                    )) {
                        ForEach(ScoreEntryMode.allCases, id: \.self) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack(spacing: 8) {
                        ForEach(CardType.allCases) { type in
                            HStack(spacing: 3) {
                                Circle()
                                    .fill(type.tintColor)
                                    .frame(width: 6, height: 6)
                                Text("\(type.label):")
                                    .foregroundStyle(.secondary)
                                Text("\(type.points)")
                                    .fontWeight(.bold)
                            }
                            .font(.caption2.monospacedDigit())
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color(.secondarySystemGroupedBackground))

                Divider()

                // Player Scoring Cards
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(preState.seatingOrder) { st in
                            playerEntryCard(for: st)
                        }
                    }
                    .padding(16)
                }
                .background(Color(.systemGroupedBackground))
                .scrollDismissesKeyboard(.interactively)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    Divider()
                    if allScoresEntered {
                        Text(summaryLine)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    } else {
                        Label(missingSummaryText, systemImage: "exclamationmark.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                            .lineLimit(1)
                            .padding(.horizontal, 16)
                    }

                    Button {
                        saveRound()
                    } label: {
                        Text(editIndex != nil ? "Update Round \(roundNumber)" : "Save Round \(roundNumber)")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!allScoresEntered)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
                }
                .background(.ultraThinMaterial)
            }
            .navigationTitle(navTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(editIndex != nil ? "Update" : "Save") {
                        saveRound()
                    }
                    .fontWeight(.bold)
                    .disabled(!allScoresEntered)
                }
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: hapticCounter)
            .onAppear {
                initializeEntries()
            }
        }
    }

    @ViewBuilder
    private func playerEntryCard(for stats: PlayerGameStats) -> some View {
        let pid = stats.player.id
        let entry = entries[pid] ?? RoundEntry()
        let isEntered = enteredPlayerIDs.contains(pid)

        VStack(alignment: .leading, spacing: 12) {
            // Top Row: Identity + Current Phase + Score Display
            HStack(alignment: .center, spacing: 10) {
                Circle()
                    .fill(stats.player.color.color)
                    .frame(width: 12, height: 12)

                VStack(alignment: .leading, spacing: 2) {
                    Text(stats.player.name)
                        .font(.headline.weight(.bold))
                    Text(phaseHint(for: stats))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                if isEntered {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(entry.points)")
                            .font(.title2.weight(.heavy).monospacedDigit())
                            .foregroundStyle(entry.wentOut ? .green : .primary)
                        Text("pts")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                } else {
                    Text("Needs score")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }

            // Status Toggles: Went Out & Phase Done
            HStack(spacing: 8) {
                Button {
                    toggleWentOut(for: pid)
                } label: {
                    Label(entry.wentOut ? "Went Out (0)" : "Went Out", systemImage: entry.wentOut ? "star.fill" : "star")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(entry.wentOut ? .green : Color(.tertiarySystemFill))
                .foregroundStyle(entry.wentOut ? .white : .primary)

                Button {
                    togglePhaseDone(for: pid, stats: stats)
                } label: {
                    Label(entry.completedPhase ? "Phase Done" : "Phase Done", systemImage: entry.completedPhase ? "checkmark.circle.fill" : "circle")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(entry.completedPhase ? Color.accentColor : Color(.tertiarySystemFill))
                .foregroundStyle(entry.completedPhase ? .white : .primary)
            }

            // Choice Mode Phase Picker
            if preState.variant.isFreeOrder && !stats.finishedAllPhases && entry.completedPhase {
                HStack {
                    Text("Completed:")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Picker("Completed Phase", selection: Binding(
                        get: { entry.phaseCompletedNumber ?? stats.remainingPhases.first ?? 1 },
                        set: { newPhase in
                            var updated = entries[pid] ?? RoundEntry()
                            updated.phaseCompletedNumber = newPhase
                            entries[pid] = updated
                        }
                    )) {
                        ForEach(stats.remainingPhases, id: \.self) { pNum in
                            if let def = PhaseDefinition.phase(number: pNum) {
                                Text("P\(pNum): \(def.shortTitle)").tag(pNum)
                            }
                        }
                    }
                    .pickerStyle(.menu)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            // Score Input Controls
            if store.entryMode == .calculator {
                cardCounterGrid(for: pid, entry: entry)
            } else {
                directPointsControls(for: pid, entry: entry)
            }
        }
        .padding(14)
        .background(
            entry.wentOut
                ? Color.green.opacity(0.08)
                : Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    entry.wentOut ? Color.green.opacity(0.6) : Color(.separator).opacity(0.35),
                    lineWidth: entry.wentOut ? 1.5 : 0.75
                )
        )
    }

    @ViewBuilder
    private func cardCounterGrid(for pid: UUID, entry: RoundEntry) -> some View {
        VStack(spacing: 8) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(CardType.allCases) { type in
                    let count = entry.cards.count(for: type)
                    HStack(spacing: 0) {
                        Button {
                            adjustCard(for: pid, type: type, delta: 1)
                        } label: {
                            HStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(type.tintColor)
                                    .frame(width: 4, height: 24)

                                VStack(alignment: .leading, spacing: 0) {
                                    Text(type.label)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.primary)
                                    Text("+\(type.points) pts")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer(minLength: 2)

                                Text("\(count)")
                                    .font(.caption.weight(.heavy).monospacedDigit())
                                    .frame(minWidth: 22, minHeight: 22)
                                    .padding(.horizontal, 4)
                                    .background(
                                        count > 0 ? type.tintColor : Color(.tertiarySystemFill),
                                        in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    )
                                    .foregroundStyle(count > 0 ? .white : .secondary)
                            }
                            .padding(.vertical, 8)
                            .padding(.leading, 8)
                            .padding(.trailing, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if count > 0 {
                            Divider()
                                .frame(height: 28)
                            Button {
                                adjustCard(for: pid, type: type, delta: -1)
                            } label: {
                                Image(systemName: "minus")
                                    .font(.caption.weight(.bold))
                                    .frame(width: 30, height: 40)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Remove one \(type.label)")
                        }
                    }
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(count > 0 ? type.tintColor.opacity(0.45) : Color(.separator).opacity(0.3), lineWidth: 1)
                    )
                }
            }

            if entry.points > 0 {
                HStack {
                    Text("\(entry.cards.totalCards) remaining \(entry.cards.totalCards == 1 ? "card" : "cards")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Clear Cards") {
                        clearPoints(for: pid)
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.red)
                }
                .padding(.top, 2)
            }
        }
    }

    @ViewBuilder
    private func directPointsControls(for pid: UUID, entry: RoundEntry) -> some View {
        let isEntered = enteredPlayerIDs.contains(pid)

        HStack(spacing: 6) {
            Button("-5") { adjustDirectPoints(for: pid, delta: -5) }
                .buttonStyle(.bordered)
                .controlSize(.small)

            TextField("—", text: Binding(
                get: { directTextByPlayer[pid] ?? "" },
                set: { newText in
                    let digitsOnly = newText.filter(\.isNumber)
                    directTextByPlayer[pid] = digitsOnly
                    var updated = entries[pid] ?? RoundEntry()
                    updated.cards.clear()
                    if let parsed = Int(digitsOnly) {
                        updated.points = max(0, parsed)
                        if updated.points > 0 { updated.wentOut = false }
                        enteredPlayerIDs.insert(pid)
                    } else {
                        updated.points = 0
                        updated.wentOut = false
                        enteredPlayerIDs.remove(pid)
                    }
                    entries[pid] = updated
                }
            ))
            .keyboardType(.numberPad)
            .multilineTextAlignment(.center)
            .font(.headline.monospacedDigit())
            .frame(width: 68)
            .padding(.vertical, 6)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            Button("+5") { adjustDirectPoints(for: pid, delta: 5) }
                .buttonStyle(.bordered)
                .controlSize(.small)

            Button("+10") { adjustDirectPoints(for: pid, delta: 10) }
                .buttonStyle(.bordered)
                .controlSize(.small)

            Button("+25") { adjustDirectPoints(for: pid, delta: 25) }
                .buttonStyle(.bordered)
                .controlSize(.small)

            Spacer()

            Button("0") { setExplicitZero(for: pid) }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .tint(isEntered && entry.points == 0 ? .green : nil)
        }
    }

    // MARK: - Actions

    private func initializeEntries() {
        let existingRound: RoundRecord? = {
            if let editIndex, game.rounds.indices.contains(editIndex) {
                return game.rounds[editIndex]
            }
            return nil
        }()

        var map: [UUID: RoundEntry] = [:]
        var textMap: [UUID: String] = [:]
        var entered: Set<UUID> = []

        for st in preState.seatingOrder {
            if let existing = existingRound?.entries[st.id] {
                var copy = existing
                if copy.phaseCompletedNumber == nil {
                    copy.phaseCompletedNumber = st.remainingPhases.first
                }
                map[st.id] = copy
                textMap[st.id] = "\(copy.points)"
                entered.insert(st.id)
            } else {
                map[st.id] = RoundEntry(
                    points: 0,
                    completedPhase: false,
                    phaseCompletedNumber: st.remainingPhases.first,
                    wentOut: false,
                    cards: CardBreakdown()
                )
                textMap[st.id] = ""
            }
        }
        entries = map
        directTextByPlayer = textMap
        enteredPlayerIDs = entered
    }

    private func toggleWentOut(for pid: UUID) {
        hapticCounter += 1
        let currentlyOut = entries[pid]?.wentOut ?? false

        // Clear any other player's Went Out state; if they had no other score entered, mark them needing a score again.
        for key in entries.keys where key != pid {
            if entries[key]?.wentOut == true {
                entries[key]?.wentOut = false
                if (entries[key]?.points ?? 0) == 0 && (entries[key]?.cards.totalCards ?? 0) == 0 {
                    enteredPlayerIDs.remove(key)
                    directTextByPlayer[key] = ""
                }
            }
        }

        var updated = entries[pid] ?? RoundEntry()
        updated.wentOut = !currentlyOut
        if updated.wentOut {
            updated.points = 0
            updated.cards.clear()
            updated.completedPhase = true
            directTextByPlayer[pid] = "0"
            enteredPlayerIDs.insert(pid)
        } else {
            updated.points = 0
            updated.cards.clear()
            directTextByPlayer[pid] = ""
            enteredPlayerIDs.remove(pid)
        }
        entries[pid] = updated
    }

    private func togglePhaseDone(for pid: UUID, stats: PlayerGameStats) {
        hapticCounter += 1
        var updated = entries[pid] ?? RoundEntry()
        updated.completedPhase.toggle()
        if updated.completedPhase && updated.phaseCompletedNumber == nil {
            updated.phaseCompletedNumber = stats.remainingPhases.first
        }
        if !updated.completedPhase && updated.wentOut {
            updated.wentOut = false
            directTextByPlayer[pid] = ""
            enteredPlayerIDs.remove(pid)
        }
        entries[pid] = updated
    }

    private func adjustCard(for pid: UUID, type: CardType, delta: Int) {
        hapticCounter += 1
        var updated = entries[pid] ?? RoundEntry()
        updated.cards.adjust(type, by: delta)
        updated.points = updated.cards.totalPoints
        if updated.points > 0 {
            updated.wentOut = false
        }
        if updated.cards.totalCards == 0 && !updated.wentOut {
            enteredPlayerIDs.remove(pid)
            directTextByPlayer[pid] = ""
        } else {
            enteredPlayerIDs.insert(pid)
            directTextByPlayer[pid] = "\(updated.points)"
        }
        entries[pid] = updated
    }

    private func adjustDirectPoints(for pid: UUID, delta: Int) {
        hapticCounter += 1
        var updated = entries[pid] ?? RoundEntry()
        updated.points = max(0, updated.points + delta)
        updated.cards.clear()
        if updated.points > 0 {
            updated.wentOut = false
        }
        enteredPlayerIDs.insert(pid)
        directTextByPlayer[pid] = "\(updated.points)"
        entries[pid] = updated
    }

    private func setExplicitZero(for pid: UUID) {
        hapticCounter += 1
        var updated = entries[pid] ?? RoundEntry()
        updated.points = 0
        updated.cards.clear()
        enteredPlayerIDs.insert(pid)
        directTextByPlayer[pid] = "0"
        entries[pid] = updated
    }

    private func clearPoints(for pid: UUID) {
        hapticCounter += 1
        var updated = entries[pid] ?? RoundEntry()
        updated.points = 0
        updated.cards.clear()
        updated.wentOut = false
        enteredPlayerIDs.remove(pid)
        directTextByPlayer[pid] = ""
        entries[pid] = updated
    }

    private func phaseHint(for stats: PlayerGameStats) -> String {
        if stats.finishedAllPhases {
            return "All phases done (Tiebreaker hand)"
        }
        if preState.variant.isFreeOrder {
            return "\(stats.completedPhases.count)/\(preState.totalPhases) phases completed"
        }
        if let num = stats.currentPhaseNumber, let def = PhaseDefinition.phase(number: num) {
            return "Phase \(def.number): \(def.shortTitle)"
        }
        return ""
    }

    private func saveRound() {
        guard allScoresEntered else { return }
        if let editIndex {
            store.updateRound(at: editIndex, entries: entries)
        } else {
            store.addRound(entries: entries, isTiebreaker: isTiebreaker)
        }
        dismiss()
    }
}
