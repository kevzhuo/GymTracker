import SwiftUI

/// An exercise name that can be corrected in place.
///
/// Exercise identity is the name string, so a typo silently forks that lift's
/// history, PR detection and Progress chart. This is the escape hatch. It edits
/// this workout's instance only — fixing a name everywhere would need a shared
/// exercise record.
///
/// Lives in its own view because callers iterate plain `Exercise` values and a
/// binding needs `@Bindable`.
struct ExerciseNameField: View {
    @Bindable var exercise: Exercise
    var font: Font = .headline

    @FocusState private var focused: Bool
    @State private var draft: String = ""

    var body: some View {
        TextField("Exercise name", text: $draft)
            .font(font)
            .foregroundStyle(Theme.textPrimary)
            .focused($focused)
            .submitLabel(.done)
            .onSubmit(commit)
            .onChange(of: focused) { _, isFocused in
                if !isFocused { commit() }
            }
            .onAppear { draft = exercise.name }
            .onChange(of: exercise.name) { _, newValue in
                // Keep the field in step if the name changes elsewhere.
                if !focused { draft = newValue }
            }
            .accessibilityLabel("Exercise name")
    }

    /// An empty field reverts instead of saving a nameless exercise, which would
    /// drop the row out of every name-matched lookup in the app.
    private func commit() {
        let trimmed = draft.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            draft = exercise.name
            return
        }
        guard trimmed != exercise.name else { return }
        exercise.name = trimmed
    }
}
