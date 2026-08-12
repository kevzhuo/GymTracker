import SwiftUI
import SwiftData

struct LogTabView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutCategory.createdAt) private var categories: [WorkoutCategory]
    @Query(sort: \WorkoutTemplate.createdAt) private var templates: [WorkoutTemplate]
    @State private var activeWorkout: Workout?
    @State private var showingCategoryEditor = false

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

                        if categories.isEmpty {
                            GTCard {
                                EmptyStateView(
                                    icon: "tag",
                                    title: "No categories yet",
                                    message: "Create your first workout category to start logging.",
                                    actionTitle: "Create category",
                                    action: { showingCategoryEditor = true }
                                )
                            }
                        } else {
                            if !templates.isEmpty {
                                templatesSection
                            }
                            categoriesSection
                        }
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
        }
    }

    private var templatesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "doc.on.doc.fill")
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
                Text("From template")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(templates) { template in
                        Button {
                            startWorkout(from: template)
                        } label: {
                            templateCard(template)
                        }
                        .buttonStyle(.pressable)
                    }
                }
                .padding(.horizontal, 2)
            }
        }
    }

    private func templateCard(_ template: WorkoutTemplate) -> some View {
        let color = template.category.map { Color(hex: $0.colorHex) } ?? Theme.accent
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(template.category?.emoji ?? "📋")
                    .font(.system(size: 22))
                Spacer()
                Image(systemName: "play.fill")
                    .font(.caption)
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(template.name)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text("\(template.exercises.count) exercises")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .padding(14)
        .frame(width: 170, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                .fill(Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(colors: [color.opacity(0.5), .clear],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1
                )
        )
        .shadow(color: color.opacity(0.18), radius: 12, x: 0, y: 6)
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "tag.fill")
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
                Text("Blank session")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)],
                      spacing: 14) {
                ForEach(categories) { category in
                    Button {
                        startWorkout(category: category)
                    } label: {
                        categoryTile(category)
                    }
                    .buttonStyle(.pressable)
                }
            }
        }
    }

    @ViewBuilder
    private func categoryTile(_ category: WorkoutCategory) -> some View {
        let color = Color(hex: category.colorHex)
        VStack(alignment: .leading, spacing: 14) {
            CategoryAvatar(emoji: category.emoji, colorHex: category.colorHex, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(category.name)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("Start")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(color)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                .fill(Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(colors: [color.opacity(0.5), .clear],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1
                )
        )
        .shadow(color: color.opacity(0.18), radius: 14, x: 0, y: 6)
    }

    private func startWorkout(category: WorkoutCategory) {
        Haptics.impact(.medium)
        let workout = Workout(date: .now, category: category)
        context.insert(workout)
        try? context.save()
        activeWorkout = workout
    }

    private func startWorkout(from template: WorkoutTemplate) {
        Haptics.impact(.medium)
        let workout = Workout(date: .now, category: template.category)
        context.insert(workout)
        for templateExercise in template.sortedExercises {
            let ex = Exercise(name: templateExercise.name, order: templateExercise.order, workout: workout)
            context.insert(ex)
            workout.exercises.append(ex)
            for setIndex in 0..<max(1, templateExercise.defaultSets) {
                let set = ExerciseSet(
                    reps: templateExercise.defaultReps,
                    weight: 0,
                    order: setIndex,
                    exercise: ex
                )
                context.insert(set)
                ex.sets.append(set)
            }
        }
        try? context.save()
        activeWorkout = workout
    }
}
