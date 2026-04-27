import SwiftUI

struct GoalsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    @State private var editing: Goal?
    @State private var creatingNew = false

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                    }
                    Spacer()
                    Text("GOALS").font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
                    Spacer()
                    Button { creatingNew = true } label: {
                        Image(systemName: "plus").foregroundStyle(Theme.Palette.textPrimary)
                    }
                }
                .padding(Theme.Spacing.l)
                HairlineDivider()

                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.goals) { goal in
                            Button { editing = goal } label: {
                                goalRow(goal)
                            }
                            .buttonStyle(.plain)
                            HairlineDivider()
                        }
                    }
                }
            }
        }
        .task { await store.refreshGoals() }
        .sheet(item: $editing) { g in
            EditGoalSheet(goal: g)
        }
        .sheet(isPresented: $creatingNew) {
            EditGoalSheet(goal: nil)
        }
    }

    private func goalRow(_ g: Goal) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.l) {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Text(g.name.uppercased())
                    .font(FFFont.ui(13, weight: .semibold))
                    .tracking(0.4)
                    .foregroundStyle(Theme.Palette.textPrimary)
                Text("\(Money.format(g.currentAmount)) / \(Money.format(g.targetAmount))")
                    .font(FFFont.mono(11))
                    .foregroundStyle(Theme.Palette.textMuted)
                    .tracking(1.0)
                ProgressBarLine(progress: g.progress)
                    .frame(height: 2)
            }
            ProgressRing(progress: g.progress, size: 64, label: "\(Int(round(g.progress * 100)))%")
        }
        .padding(Theme.Spacing.l)
    }
}

struct EditGoalSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    let goal: Goal?

    @State private var name = ""
    @State private var targetString = ""
    @State private var hasDate = false
    @State private var date = Date().addingTimeInterval(60*60*24*90)
    @State private var note = ""
    @State private var contribution = ""
    @State private var isBusy = false
    @State private var errorMessage: String?
    @State private var showDeleteConfirm = false

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                        }
                        Spacer()
                        Text(goal == nil ? "NEW GOAL" : "EDIT GOAL")
                            .font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
                        Spacer()
                        if goal != nil {
                            Button { showDeleteConfirm = true } label: {
                                Image(systemName: "trash").foregroundStyle(Theme.Palette.danger)
                            }
                        } else {
                            Image(systemName: "xmark").opacity(0)
                        }
                    }
                    HairlineDivider()

                    FFTextField(label: "NAME", text: $name)

                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Text("TARGET AMOUNT").microLabel()
                        HStack {
                            Text("$").font(FFFont.display(24)).foregroundStyle(Theme.Palette.textMuted)
                            TextField("0", text: $targetString)
                                .keyboardType(.decimalPad)
                                .font(FFFont.display(30))
                                .foregroundStyle(Theme.Palette.textPrimary)
                        }
                        HairlineDivider()
                    }

                    Toggle(isOn: $hasDate) {
                        Text("TARGET DATE").microLabel()
                    }
                    .tint(.white)
                    if hasDate {
                        DatePicker("", selection: $date, displayedComponents: .date)
                            .datePickerStyle(.compact)
                            .labelsHidden()
                            .tint(.white)
                    }

                    FFTextField(label: "NOTE", text: $note)

                    if goal != nil {
                        HairlineDivider()
                        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                            Text("CONTRIBUTE").microLabel()
                            HStack {
                                TextField("Amount", text: $contribution)
                                    .keyboardType(.decimalPad)
                                    .font(FFFont.ui(17))
                                    .foregroundStyle(Theme.Palette.textPrimary)
                                Button {
                                    Task { await contribute() }
                                } label: {
                                    Text("ADD")
                                        .font(FFFont.mono(11, weight: .semibold))
                                        .tracking(1.8)
                                        .padding(.horizontal, Theme.Spacing.l)
                                        .padding(.vertical, Theme.Spacing.s)
                                        .foregroundStyle(.black)
                                        .background(Color.white)
                                }
                                .buttonStyle(.plain)
                            }
                            HairlineDivider()
                        }
                    }

                    if let errorMessage {
                        Text(errorMessage).font(FFFont.mono(11)).foregroundStyle(Theme.Palette.danger)
                    }

                    PrimaryButton(title: "Save", isBusy: isBusy, isEnabled: !name.isEmpty && Double(targetString) ?? 0 > 0) {
                        Task { await save() }
                    }
                }
                .padding(Theme.Spacing.l)
            }
        }
        .onAppear {
            if let g = goal {
                name = g.name
                targetString = String(format: "%.0f", g.targetAmount)
                hasDate = g.targetDate != nil
                if let d = g.targetDate { date = d }
                note = g.note
            }
        }
        .alert("Delete Goal?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { Task { await delete() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
    }

    private func save() async {
        isBusy = true; defer { isBusy = false }
        do {
            try await store.saveGoal(
                name: name,
                target: Double(targetString) ?? 0,
                targetDate: hasDate ? date : nil,
                note: note,
                existingId: goal?.id
            )
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }

    private func contribute() async {
        guard let id = goal?.id, let v = Double(contribution), v > 0 else { return }
        isBusy = true; defer { isBusy = false }
        do {
            try await store.contribute(goalId: id, amount: v)
            contribution = ""
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }

    private func delete() async {
        guard let id = goal?.id else { return }
        isBusy = true; defer { isBusy = false }
        do {
            try await store.deleteGoal(id: id)
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }
}
