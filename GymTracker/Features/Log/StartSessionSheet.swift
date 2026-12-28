import SwiftUI
import SwiftData

/// Home uses the same picker for a new session today and a backdated heatmap entry.
struct StartSessionSheet: View {
    @Environment(\.modelContext) private var context
    @State private var showingCategoryEditor = false
    @Environment(\.dismiss) private var dismiss

    let date: Date
    var onStart: (Workout) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        Text(dayLabel)
                            .font(.title2.bold())
                            .foregroundStyle(Theme.textPrimary)

                        SessionStarter(
                            onPickCategory: { category in
                                start(WorkoutFactory.blankSession(category: category, on: date, in: context))
                            },
                            onPickTemplate: { template in
                                start(WorkoutFactory.session(from: template, on: date, in: context))
                            },
                            onCreateCategory: { showingCategoryEditor = true }
                        )
                    }
                    .padding(20)
                }
            }
            .navigationTitle("New session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .sheet(isPresented: $showingCategoryEditor) { CategoryEditorView() }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.background)
    }

    private var dayLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }

    private func start(_ workout: Workout) {
        Haptics.impact(.medium)
        onStart(workout)
    }
}
