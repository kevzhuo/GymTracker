import SwiftUI

struct CategoryColorPicker: View {
    @Binding var selectedHex: String

    private let columns = [GridItem(.adaptive(minimum: 44), spacing: 12)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(Theme.categoryPalette, id: \.self) { hex in
                let isSelected = hex.lowercased() == selectedHex.lowercased()
                Button {
                    Haptics.selection()
                    selectedHex = hex
                } label: {
                    Circle()
                        .fill(Color(hex: hex))
                        .frame(width: 44, height: 44)
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white.opacity(isSelected ? 0.95 : 0.0), lineWidth: 3)
                        )
                        .overlay(
                            Image(systemName: "checkmark")
                                .font(.system(size: 16, weight: .heavy))
                                .foregroundStyle(.white)
                                .opacity(isSelected ? 1 : 0)
                        )
                        .scaleEffect(isSelected ? 1.05 : 1.0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
