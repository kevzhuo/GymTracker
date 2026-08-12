import SwiftUI
import SwiftData

struct CategoryListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutCategory.createdAt) private var categories: [WorkoutCategory]
    @State private var editing: WorkoutCategory?
    @State private var showingNew = false
    @State private var pendingDelete: WorkoutCategory?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if categories.isEmpty {
                VStack {
                    GTCard {
                        EmptyStateView(
                            icon: "tag",
                            title: "No categories",
                            message: "Create your first to start logging workouts."
                        )
                    }
                    .padding(20)
                    Spacer()
                }
            } else {
                List {
                    ForEach(categories) { category in
                        Button {
                            editing = category
                        } label: {
                            row(category)
                        }
                        .buttonStyle(.pressable)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                pendingDelete = category
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("Categories")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.impact(.light)
                    showingNew = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Theme.accent)
                }
                .accessibilityLabel("Add category")
            }
        }
        .sheet(isPresented: $showingNew) {
            CategoryEditorView()
        }
        .sheet(item: $editing) { category in
            CategoryEditorView(existing: category)
        }
        .confirmationDialog(
            confirmationText,
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let pendingDelete { delete(pendingDelete) }
            }
            Button("Cancel", role: .cancel) { pendingDelete = nil }
        }
    }

    /// Counts saved workouts only — an in-progress session isn't history yet.
    private func finishedCount(_ category: WorkoutCategory) -> Int {
        category.workouts.filter(\.isFinished).count
    }

    private var confirmationText: String {
        guard let c = pendingDelete else { return "" }
        let count = finishedCount(c)
        if count == 0 { return "Delete “\(c.name)”?" }
        return "Delete “\(c.name)”? \(count) workout\(count == 1 ? "" : "s") will lose this category but stay in History."
    }

    @ViewBuilder
    private func row(_ category: WorkoutCategory) -> some View {
        let color = Color(hex: category.colorHex)
        GTCard(padding: 14) {
            HStack(spacing: 14) {
                CategoryAvatar(emoji: category.emoji, colorHex: category.colorHex, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(category.name)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("\(finishedCount(category)) workout\(finishedCount(category) == 1 ? "" : "s")")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Circle()
                    .fill(color)
                    .frame(width: 14, height: 14)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    private func delete(_ category: WorkoutCategory) {
        Haptics.impact(.medium)
        context.delete(category)
        try? context.save()
        pendingDelete = nil
    }
}
