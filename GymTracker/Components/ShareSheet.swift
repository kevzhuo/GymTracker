import SwiftUI
import UIKit

/// The system share sheet for a file URL.
///
/// `ShareLink` would be the SwiftUI-native choice, but it wants its item up
/// front — and building an export means encoding the entire workout history.
/// Presenting this from a `sheet(item:)` lets the file be built on tap instead.
struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
