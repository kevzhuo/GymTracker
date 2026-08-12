import SwiftUI
import SwiftData

struct TemplateEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \WorkoutCategory.createdAt) private var categories: [WorkoutCategory]

    var existing: WorkoutTemplate? = nil
    var prefilledName: String? = nil
    var prefilledCategory: WorkoutCategory? = nil
    var prefilledExercises: [(name: String, sets: Int, reps: Int, kind: ExerciseKind, seconds: Int)] = []

    @State private var name: String = ""
    @State private var selectedCategoryId: UUID?
    @State private var rows: [Row] = []

    struct Row: Identifiable {
        let id = UUID()
        var name: String
        var sets: Int
        var reps: Int
        var kind: ExerciseKind = .weighted
        var seconds: Int = 30
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        nameCard
                        categoryCard
                        exercisesCard
                        PrimaryButton(title: existing == nil ? "Create template" : "Save changes",
                                      systemImage: "checkmark") { save() }
                            .disabled(!isValid)
                            .opacity(isValid ? 1 : 0.5)
                    }
                    .padding(20)
                }
            }
            .navigationTitle(existing == nil ? "New Template" : "Edit Template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .onAppear(perform: load)
        }
        .presentationBackground(Theme.background)
    }

    private var isValid: Bool {
        // `save()` drops blank-name rows, so require at least one named exercise —
        // otherwise a template could be saved that produces an empty session.
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && rows.contains { !$0.name.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    private var nameCard: some View {
        GTCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Name")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary)
                TextField("Push Day", text: $name)
                    .font(.title3.weight(.semibold))
                    .padding(.vertical, 12)
                    .padding(.horizontal, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Theme.surfaceElevated)
                    )
            }
        }
    }

    private var categoryCard: some View {
        GTCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Category")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary)
                if categories.isEmpty {
                    Text("Create a category in Settings first.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(categories) { category in
                                SelectableChip(
                                    label: "\(category.emoji) \(category.name)",
                                    fillColor: Color(hex: category.colorHex),
                                    isSelected: selectedCategoryId == category.id
                                ) {
                                    selectedCategoryId = category.id
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var exercisesCard: some View {
        GTCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Exercises")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                    Spacer()
                    Text("\(rows.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.textTertiary)
                }

                ForEach($rows) { $row in
                    rowEditor(row: $row) {
                        if let idx = rows.firstIndex(where: { $0.id == row.id }) {
                            withAnimation { _ = rows.remove(at: idx) }
                        }
                    }
                }

                DashedAddButton(title: "Add exercise") {
                    Haptics.impact(.light)
                    withAnimation { rows.append(Row(name: "", sets: 3, reps: 8)) }
                }
            }
        }
    }

    @ViewBuilder
    private func rowEditor(row: Binding<Row>, onDelete: @escaping () -> Void) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                TextField("Exercise name", text: row.name)
                    .font(.subheadline.weight(.semibold))
                    .padding(.vertical, 10)
                    .padding(.horizontal, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Theme.surfaceElevated)
                    )
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "minus.circle.fill")
                        .foregroundStyle(Theme.danger.opacity(0.7))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove exercise")
            }
            Picker("Measured by", selection: row.kind) {
                ForEach(ExerciseKind.allCases) { kind in
                    Text(kind.label).tag(kind)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 14) {
                stepper(label: "Sets", value: row.sets, range: 1...20)
                // A timed exercise has a hold, not a rep count.
                if row.wrappedValue.kind == .duration {
                    stepper(label: "Sec", value: row.seconds, range: 5...600, step: 5)
                } else {
                    stepper(label: "Reps", value: row.reps, range: 1...50)
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.chip, style: .continuous)
                .fill(Theme.surface)
        )
    }

    /// Native Stepper — auto-announces its label + value to VoiceOver, unlike the
    /// old icon-only +/- buttons which all read identically.
    private func stepper(label: String, value: Binding<Int>, range: ClosedRange<Int>,
                         step: Int = 1) -> some View {
        Stepper(value: value, in: range, step: step) {
            HStack(spacing: 6) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
                Text("\(value.wrappedValue)")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .accessibilityLabel(label)
        .accessibilityValue("\(value.wrappedValue)")
        .frame(maxWidth: .infinity)
    }

    private func load() {
        if let existing {
            name = existing.name
            selectedCategoryId = existing.category?.id
            rows = existing.sortedExercises.map {
                Row(name: $0.name, sets: $0.defaultSets, reps: $0.defaultReps,
                    kind: $0.kind, seconds: $0.defaultSeconds)
            }
        } else {
            if let prefilledName { name = prefilledName }
            if let prefilledCategory { selectedCategoryId = prefilledCategory.id }
            if !prefilledExercises.isEmpty {
                rows = prefilledExercises.map {
                    Row(name: $0.name, sets: $0.sets, reps: $0.reps,
                        kind: $0.kind, seconds: $0.seconds)
                }
            }
            if selectedCategoryId == nil { selectedCategoryId = categories.first?.id }
            if rows.isEmpty { rows = [Row(name: "", sets: 3, reps: 8)] }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }
        let category = categories.first { $0.id == selectedCategoryId }

        if let existing {
            existing.name = trimmedName
            existing.category = category
            for ex in existing.exercises { context.delete(ex) }
            existing.exercises = []
            for (idx, row) in rows.enumerated() where !row.name.trimmingCharacters(in: .whitespaces).isEmpty {
                let te = TemplateExercise(
                    name: row.name.trimmingCharacters(in: .whitespaces),
                    order: idx,
                    defaultSets: row.sets,
                    defaultReps: row.reps,
                    kind: row.kind,
                    defaultSeconds: row.seconds,
                    template: existing
                )
                context.insert(te)
                existing.exercises.append(te)
            }
        } else {
            let template = WorkoutTemplate(name: trimmedName, category: category)
            context.insert(template)
            for (idx, row) in rows.enumerated() where !row.name.trimmingCharacters(in: .whitespaces).isEmpty {
                let te = TemplateExercise(
                    name: row.name.trimmingCharacters(in: .whitespaces),
                    order: idx,
                    defaultSets: row.sets,
                    defaultReps: row.reps,
                    kind: row.kind,
                    defaultSeconds: row.seconds,
                    template: template
                )
                context.insert(te)
                template.exercises.append(te)
            }
        }
        try? context.save()
        Haptics.notify(.success)
        dismiss()
    }
}
