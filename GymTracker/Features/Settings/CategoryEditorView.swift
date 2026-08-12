import SwiftUI
import SwiftData

struct CategoryEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var existing: WorkoutCategory? = nil
    @State private var name: String = ""
    @State private var emoji: String = "💪"
    @State private var colorHex: String = Theme.categoryPalette[0]

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        previewCard

                        GTCard {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Name")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textTertiary)
                                TextField("Chest Day", text: $name)
                                    .font(.title3.weight(.semibold))
                                    .padding(.vertical, 12)
                                    .padding(.horizontal, 14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Theme.surfaceElevated)
                                    )
                            }
                        }

                        GTCard {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Emoji")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textTertiary)
                                HStack {
                                    EmojiField(emoji: $emoji)
                                    Spacer()
                                    Text("Tap to pick from your\nkeyboard emoji panel.")
                                        .font(.caption)
                                        .foregroundStyle(Theme.textTertiary)
                                        .multilineTextAlignment(.trailing)
                                }
                            }
                        }

                        GTCard {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Color")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textTertiary)
                                CategoryColorPicker(selectedHex: $colorHex)
                            }
                        }

                        PrimaryButton(title: existing == nil ? "Create category" : "Save changes",
                                      systemImage: "checkmark") {
                            save()
                        }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || emoji.isEmpty)
                        .opacity((name.trimmingCharacters(in: .whitespaces).isEmpty || emoji.isEmpty) ? 0.5 : 1)
                    }
                    .padding(20)
                }
            }
            .navigationTitle(existing == nil ? "New Category" : "Edit Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    emoji = existing.emoji
                    colorHex = existing.colorHex
                }
            }
        }
        .presentationBackground(Theme.background)
    }

    private var previewCard: some View {
        let color = Color(hex: colorHex)
        return GTCard {
            HStack(spacing: 14) {
                CategoryAvatar(emoji: emoji, colorHex: colorHex, size: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text(name.isEmpty ? "Category name" : name)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(name.isEmpty ? Theme.textTertiary : Theme.textPrimary)
                    Text("Preview")
                        .font(.caption)
                        .foregroundStyle(color)
                }
                Spacer()
            }
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !emoji.isEmpty else { return }
        if let existing {
            existing.name = trimmed
            existing.emoji = emoji
            existing.colorHex = colorHex
        } else {
            let c = WorkoutCategory(name: trimmed, emoji: emoji, colorHex: colorHex)
            context.insert(c)
        }
        try? context.save()
        Haptics.notify(.success)
        dismiss()
    }
}
