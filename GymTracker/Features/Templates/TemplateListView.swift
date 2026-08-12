import SwiftUI
import SwiftData

struct TemplateListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutTemplate.createdAt) private var templates: [WorkoutTemplate]
    @State private var editing: WorkoutTemplate?
    @State private var showingNew = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if templates.isEmpty {
                VStack {
                    GTCard {
                        EmptyStateView(
                            icon: "doc.on.doc",
                            title: "No templates yet",
                            message: "Save a routine to reuse the structure each session."
                        )
                    }
                    .padding(20)
                    Spacer()
                }
            } else {
                List {
                    ForEach(templates) { template in
                        Button {
                            editing = template
                        } label: {
                            row(template)
                        }
                        .buttonStyle(.pressable)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                delete(template)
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
        .navigationTitle("Templates")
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
                .accessibilityLabel("Add template")
            }
        }
        .sheet(isPresented: $showingNew) {
            TemplateEditorView()
        }
        .sheet(item: $editing) { template in
            TemplateEditorView(existing: template)
        }
    }

    @ViewBuilder
    private func row(_ template: WorkoutTemplate) -> some View {
        let color = template.category.map { Color(hex: $0.colorHex) } ?? Theme.accent
        GTCard(padding: 14) {
            HStack(spacing: 14) {
                CategoryAvatar(
                    emoji: template.category?.emoji ?? "📋",
                    colorHex: template.category?.colorHex ?? "#E8B04B",
                    size: 48,
                    shape: .roundedRect
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(template.name)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    HStack(spacing: 6) {
                        if let cat = template.category {
                            Text(cat.name)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(color)
                        }
                        Text("·")
                            .foregroundStyle(Theme.textTertiary)
                        Text("\(template.exercises.count) exercises")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    private func delete(_ template: WorkoutTemplate) {
        Haptics.impact(.medium)
        context.delete(template)
        try? context.save()
    }
}
