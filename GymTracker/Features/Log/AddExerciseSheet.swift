import SwiftUI
import SwiftData

struct AddExerciseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var allExercises: [Exercise]
    @State private var name: String = ""
    /// Nil until the user touches the picker, which lets the caller fall back to
    /// however this exercise was logged last time.
    @State private var pickedKind: ExerciseKind?
    var onAdd: (String, ExerciseKind?) -> Void

    /// Kind used the last time this exact name was logged, so the picker shows
    /// what the user will actually get if they leave it alone.
    ///
    /// Resolved by most recent workout — matching `ActiveSessionView`'s own
    /// lookup. Taking the query's first match instead would order by *name* and
    /// could show one kind while the session created another.
    private var inferredKind: ExerciseKind {
        let key = name.trimmingCharacters(in: .whitespaces).lowercased()
        guard !key.isEmpty else { return .weighted }
        let match = allExercises
            .filter {
                $0.workout?.isFinished == true
                    && $0.name.trimmingCharacters(in: .whitespaces).lowercased() == key
            }
            .max { ($0.workout?.date ?? .distantPast) < ($1.workout?.date ?? .distantPast) }
        return match?.kind ?? .weighted
    }

    private var suggestions: [String] {
        let distinct = Set(allExercises.map { $0.name.trimmingCharacters(in: .whitespaces) })
            .filter { !$0.isEmpty }
        if name.isEmpty { return Array(distinct.sorted()).prefix(8).map { $0 } }
        let q = name.lowercased()
        return distinct.filter { $0.lowercased().contains(q) }.sorted().prefix(8).map { $0 }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                VStack(alignment: .leading, spacing: 16) {
                    Text("Exercise name")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                        .padding(.top, 8)

                    TextField("Bench Press", text: $name)
                        .font(.title2.weight(.semibold))
                        .padding(.vertical, 14)
                        .padding(.horizontal, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Theme.surface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Theme.strokeStrong, lineWidth: 1)
                        )

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Measured by")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textTertiary)
                        Picker("Measured by", selection: Binding(
                            get: { pickedKind ?? inferredKind },
                            set: { pickedKind = $0 }
                        )) {
                            ForEach(ExerciseKind.allCases) { kind in
                                Text(kind.label).tag(kind)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    if !suggestions.isEmpty {
                        Text("Recent")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textTertiary)
                        ScrollView {
                            VStack(spacing: 8) {
                                ForEach(suggestions, id: \.self) { s in
                                    Button {
                                        name = s
                                    } label: {
                                        HStack {
                                            Image(systemName: "clock.arrow.circlepath")
                                                .foregroundStyle(Theme.textTertiary)
                                            Text(s)
                                                .foregroundStyle(Theme.textPrimary)
                                            Spacer()
                                        }
                                        .padding(.vertical, 10)
                                        .padding(.horizontal, 14)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(Theme.surface)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    Spacer()

                    PrimaryButton(title: "Add exercise", systemImage: "plus") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        onAdd(trimmed, pickedKind)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    .opacity(name.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
                }
                .padding(20)
            }
            .navigationTitle("New Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .presentationBackground(Theme.background)
    }
}
