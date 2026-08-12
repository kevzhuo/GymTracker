import SwiftUI
import SwiftData

struct LogTabView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutCategory.createdAt) private var categories: [WorkoutCategory]
    @State private var activeWorkout: Workout?
    @State private var showingCategoryEditor = false

    /// The day the next session will be logged against. Resets to today whenever
    /// the tab reappears, so a one-off backdated entry can't silently stick
    /// around and mis-date tomorrow's workout.
    @State private var logDate: Date = .now
    @State private var showingDatePicker = false

    private var isBackdated: Bool { !Calendar.current.isDateInToday(logDate) }

    var body: some View {
        NavigationStack {
            ZStack {
                GymBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Ready to lift?")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                            Text(categories.isEmpty ? "Set up first" : "Start a session")
                                .font(.largeTitle.bold())
                                .foregroundStyle(Theme.textPrimary)
                        }
                        .padding(.top, 4)

                        if !categories.isEmpty {
                            dateSelector
                        }

                        SessionStarter(
                            onPickCategory: { startWorkout(category: $0) },
                            onPickTemplate: { startWorkout(from: $0) },
                            onCreateCategory: { showingCategoryEditor = true }
                        )
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Log")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(item: $activeWorkout) { workout in
                ActiveSessionView(workout: workout)
            }
            .sheet(isPresented: $showingCategoryEditor) {
                CategoryEditorView()
            }
            .sheet(isPresented: $showingDatePicker) {
                LogDatePickerSheet(date: $logDate)
            }
            .onAppear { logDate = .now }
        }
    }

    /// Lets the user log a session they forgot to record on the day.
    private var dateSelector: some View {
        Button {
            Haptics.selection()
            showingDatePicker = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "calendar")
                    .font(.subheadline)
                    .foregroundStyle(isBackdated ? Theme.accent : Theme.textTertiary)
                Text("Logging for")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                Text(dateLabel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isBackdated ? Theme.accent : Theme.textPrimary)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                    .fill(isBackdated ? Theme.accentSoft : Theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous)
                    .strokeBorder(isBackdated ? Theme.accent.opacity(0.35) : Theme.stroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Logging for \(dateLabel). Double tap to change the date.")
    }

    private var dateLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(logDate) { return "Today" }
        if calendar.isDateInYesterday(logDate) { return "Yesterday" }
        return logDate.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    private func startWorkout(category: WorkoutCategory) {
        Haptics.impact(.medium)
        activeWorkout = WorkoutFactory.blankSession(category: category, on: logDate, in: context)
    }

    private func startWorkout(from template: WorkoutTemplate) {
        Haptics.impact(.medium)
        activeWorkout = WorkoutFactory.session(from: template, on: logDate, in: context)
    }
}

/// Day picker for backdating a session. Capped at today — you can't log a
/// workout you haven't done yet.
struct LogDatePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var date: Date

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                VStack(spacing: 20) {
                    DatePicker("Workout date", selection: $date,
                               in: ...Date(), displayedComponents: [.date])
                        .datePickerStyle(.graphical)
                        .tint(Theme.accent)
                        .padding(.horizontal, 4)

                    if !Calendar.current.isDateInToday(date) {
                        Button {
                            Haptics.selection()
                            date = .now
                        } label: {
                            Label("Back to today", systemImage: "arrow.uturn.backward")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Workout date")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Theme.background)
    }
}
