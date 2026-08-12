import SwiftUI
import SwiftData

/// The template row + category grid used to kick off a session. Lives in the Log
/// tab and, in sheet form, behind the Home heatmap's "log a workout here" action,
/// so both entry points offer exactly the same choices.
///
/// Purely presentational — it reports the chosen category or template upward and
/// lets the caller decide what date to create the workout on.
struct SessionStarter: View {
    @Query(sort: \WorkoutCategory.createdAt) private var categories: [WorkoutCategory]
    @Query(sort: \WorkoutTemplate.createdAt) private var templates: [WorkoutTemplate]

    var onPickCategory: (WorkoutCategory) -> Void
    var onPickTemplate: (WorkoutTemplate) -> Void
    var onCreateCategory: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            if categories.isEmpty {
                GTCard {
                    EmptyStateView(
                        icon: "tag",
                        title: "No categories yet",
                        message: "Create your first workout category to start logging.",
                        actionTitle: "Create category",
                        action: onCreateCategory
                    )
                }
            } else {
                if !templates.isEmpty {
                    templatesSection
                }
                categoriesSection
            }
        }
    }

    private var templatesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(icon: "doc.on.doc.fill", title: "From template")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(templates) { template in
                        Button {
                            onPickTemplate(template)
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

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(icon: "tag.fill", title: "Blank session")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)],
                      spacing: 14) {
                ForEach(categories) { category in
                    Button {
                        onPickCategory(category)
                    } label: {
                        categoryTile(category)
                    }
                    .buttonStyle(.pressable)
                }
            }
        }
    }

    private func sectionHeader(icon: String, title: String) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(Theme.textTertiary)
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.textTertiary)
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
}
