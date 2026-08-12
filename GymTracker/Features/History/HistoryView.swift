import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    /// Finished workouts only. An in-progress session lives in the Home resume
    /// banner until it's saved.
    @Query(filter: #Predicate<Workout> { $0.isFinished },
           sort: \Workout.date, order: .reverse) private var workouts: [Workout]
    @Query(sort: \WorkoutCategory.createdAt) private var categories: [WorkoutCategory]
    @State private var selectedCategory: WorkoutCategory?
    @State private var searchText: String = ""
    @State private var undo: UndoToast?
    @State private var showingCategoryEditor = false

    var filtered: [Workout] {
        var result = workouts
        if let cat = selectedCategory {
            result = result.filter { $0.category?.id == cat.id }
        }
        let q = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        if !q.isEmpty {
            result = result.filter { workout in
                if workout.category?.name.lowercased().contains(q) == true { return true }
                if workout.notes.lowercased().contains(q) { return true }
                return workout.exercises.contains { $0.name.lowercased().contains(q) }
            }
        }
        return result
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GymBackground()
                VStack(spacing: 0) {
                    if !categories.isEmpty {
                        filterBar
                    }
                    if filtered.isEmpty {
                        GTCard {
                            EmptyStateView(
                                icon: workouts.isEmpty ? "tray" : "magnifyingglass",
                                title: emptyTitle,
                                message: emptyMessage,
                                actionTitle: categories.isEmpty ? "Create category" : nil,
                                action: categories.isEmpty ? { showingCategoryEditor = true } : nil
                            )
                        }
                        .padding(20)
                        Spacer()
                    } else {
                        List {
                            ForEach(filtered) { workout in
                                ZStack {
                                    NavigationLink(value: workout) { EmptyView() }
                                        .opacity(0)
                                    WorkoutRowCard(workout: workout)
                                }
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        delete(workout)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                                .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                    Button {
                                        duplicate(workout)
                                    } label: {
                                        Label("Repeat", systemImage: "arrow.triangle.2.circlepath")
                                    }
                                    .tint(Theme.success)
                                }
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                    }
                }
            }
            .navigationTitle("History")
            .navigationDestination(for: Workout.self) { workout in
                WorkoutDetailView(workout: workout)
            }
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .automatic),
                        prompt: "Search exercises or notes")
            .sheet(isPresented: $showingCategoryEditor) {
                CategoryEditorView()
            }
            .undoToast($undo)
        }
    }

    private var emptyTitle: String {
        if workouts.isEmpty { return "No workouts yet" }
        if !searchText.isEmpty { return "No matches" }
        return "No workouts in this filter"
    }

    private var emptyMessage: String {
        if workouts.isEmpty { return "Log a session and it will appear here." }
        if !searchText.isEmpty { return "Try a different keyword or clear the search." }
        return "Try selecting a different category."
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                SelectableChip(label: "All", isSelected: selectedCategory == nil) {
                    withAnimation { selectedCategory = nil }
                }
                ForEach(categories) { category in
                    let isSelected = selectedCategory?.id == category.id
                    SelectableChip(label: "\(category.emoji) \(category.name)",
                                   fillColor: Color(hex: category.colorHex),
                                   isSelected: isSelected) {
                        withAnimation { selectedCategory = isSelected ? nil : category }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
    }

    private func delete(_ workout: Workout) {
        Haptics.impact(.medium)
        let snapshot = WorkoutSnapshot(workout)
        context.delete(workout)
        try? context.save()
        undo = UndoToast(message: "Workout deleted") {
            snapshot.restore(into: context)
        }
    }

    private func duplicate(_ workout: Workout) {
        Haptics.notify(.success)
        // A completed copy, not a live session: it lands in History straight
        // away, so the workout is finished and its sets are marked done.
        let new = Workout(date: .now, notes: "", isFinished: true, category: workout.category)
        context.insert(new)
        for ex in workout.exercises.sorted(by: { $0.order < $1.order }) {
            let newEx = Exercise(name: ex.name, order: ex.order, kind: ex.kind, workout: new)
            context.insert(newEx)
            new.exercises.append(newEx)
            for set in ex.sortedSets {
                let newSet = ExerciseSet(reps: set.reps, weight: set.weight, order: set.order,
                                         seconds: set.seconds, isDone: true, exercise: newEx)
                context.insert(newSet)
                newEx.sets.append(newSet)
            }
        }
        try? context.save()
    }
}
