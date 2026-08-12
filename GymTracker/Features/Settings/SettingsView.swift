import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var context

    /// Wraps the export URL so it can drive a `sheet(item:)`.
    struct ShareFile: Identifiable {
        let url: URL
        var id: String { url.path }
    }

    @State private var shareURL: ShareFile?
    @State private var exportError: String?

    @AppStorage("weightUnit") private var unit: WeightUnit = .lb
    @AppStorage("bodyWeightLb") private var bodyWeightLb: Double = 0
    @AppStorage("hapticsEnabled") private var hapticsEnabled: Bool = true
    @AppStorage(GymTrackerApp.recoveredStoreKey) private var recoveredStorePath: String?

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GymBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        sectionLabel("Workout")
                        NavigationLink {
                            CategoryListView()
                        } label: {
                            settingsRow(
                                icon: "tag.fill",
                                tint: Theme.accent,
                                title: "Categories",
                                subtitle: "Create, edit, delete"
                            )
                        }
                        .buttonStyle(.pressable)
                        NavigationLink {
                            TemplateListView()
                        } label: {
                            settingsRow(
                                icon: "doc.on.doc.fill",
                                tint: Color(hex: "#5A7FC9"),
                                title: "Templates",
                                subtitle: "Reusable session blueprints"
                            )
                        }
                        .buttonStyle(.pressable)

                        sectionLabel("Preferences")
                        preferencesCard

                        sectionLabel("Data")
                        exportCard

                        if recoveredStorePath != nil {
                            sectionLabel("Recovered data")
                            recoveredStoreCard
                        }

                        sectionLabel("About")
                        GTCard(padding: 16) {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Image(systemName: "dumbbell.fill")
                                        .foregroundStyle(Theme.accent)
                                    Text("GymTracker")
                                        .font(.headline)
                                        .foregroundStyle(Theme.textPrimary)
                                    Spacer()
                                    Text("v\(appVersion)")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(Theme.textTertiary)
                                }
                                Text("On-device only. No accounts, no tracking, no cloud.")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .sheet(item: $shareURL) { file in
                ShareSheet(url: file.url)
            }
        }
    }

    private var preferencesCard: some View {
        GTCard(padding: 16) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Units")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Picker("Units", selection: $unit) {
                        ForEach(WeightUnit.allCases) { u in
                            Text(u.label).tag(u)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Divider().overlay(Theme.stroke)

                bodyWeightField

                Divider().overlay(Theme.stroke)

                Toggle(isOn: $hapticsEnabled) {
                    Text("Haptics")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                }
                .tint(Theme.accent)
            }
        }
    }

    /// Everything lives in the app sandbox with no server copy, so an export is
    /// the only backup that survives uninstalling.
    private var exportCard: some View {
        GTCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Export your history")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("JSON keeps every detail. CSV opens in a spreadsheet, one row per set.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                if let exportError {
                    Text(exportError)
                        .font(.caption)
                        .foregroundStyle(Theme.danger)
                }

                HStack(spacing: 12) {
                    exportButton(title: "JSON", systemImage: "curlybraces") {
                        try WorkoutExport.writeJSON(from: context)
                    }
                    exportButton(title: "CSV", systemImage: "tablecells") {
                        try WorkoutExport.writeCSV(from: context)
                    }
                }
            }
        }
    }

    /// Builds the file on tap, then hands it to a share sheet. Writing eagerly
    /// for both formats on every render would mean encoding the whole history
    /// just to draw a settings screen.
    private func exportButton(title: String, systemImage: String,
                              build: @escaping () throws -> URL) -> some View {
        Button {
            Haptics.selection()
            do {
                exportError = nil
                shareURL = ShareFile(url: try build())
            } catch {
                exportError = "Couldn't build the \(title) file. \(error.localizedDescription)"
            }
        } label: {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Capsule().fill(Theme.accentSoft))
        }
        .buttonStyle(.plain)
    }

    /// Used to turn bodyweight sets into volume: 10 pull-ups moves ten times your
    /// body weight. Optional — leave it blank and those exercises simply don't
    /// count toward volume rather than being counted wrongly.
    private var bodyWeightField: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Body weight")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                TextField("—", text: bodyWeightText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(width: 76)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                            .fill(Theme.surfaceElevated)
                    )
                    .accessibilityLabel("Body weight in \(unit.symbol)")
                Text(unit.symbol)
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
            }
            Text("Counts bodyweight exercises like pull-ups toward total volume.")
                .font(.caption)
                .foregroundStyle(Theme.textTertiary)
        }
    }

    /// Bridges the pounds-canonical stored value to a display-unit text field.
    private var bodyWeightText: Binding<String> {
        Binding(
            get: { bodyWeightLb <= 0 ? "" : unit.format(bodyWeightLb) },
            set: { bodyWeightLb = unit.toPounds(Double($0) ?? 0) }
        )
    }

    /// Shown only after `quarantineStore` moved an unreadable store aside. Gives
    /// the user a way to get that file off the device before they lose interest
    /// in it, and a way to dismiss the notice once they have.
    @ViewBuilder
    private var recoveredStoreCard: some View {
        if let path = recoveredStorePath {
            let url = URL(fileURLWithPath: path)
            GTCard(padding: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.arrow.circlepath")
                            .foregroundStyle(Theme.accent)
                        Text("Earlier data set aside")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                    }
                    Text("GymTracker couldn't open your workout history on a previous launch and started a fresh one. The old file was kept — export it if you'd like to try recovering it.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                    Text(url.lastPathComponent)
                        .font(.caption.monospaced())
                        .foregroundStyle(Theme.textTertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    HStack(spacing: 12) {
                        if FileManager.default.fileExists(atPath: path) {
                            ShareLink(item: url) {
                                Label("Export", systemImage: "square.and.arrow.up")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.accent)
                                    .padding(.vertical, 8)
                                    .padding(.horizontal, 14)
                                    .background(Capsule().fill(Theme.accentSoft))
                            }
                        }
                        Button {
                            Haptics.selection()
                            recoveredStorePath = nil
                        } label: {
                            Text("Dismiss")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 14)
                                .background(Capsule().fill(Theme.surfaceElevated))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func sectionLabel(_ s: String) -> some View {
        Text(s.uppercased())
            .font(.caption.weight(.bold))
            .foregroundStyle(Theme.textTertiary)
            .padding(.leading, 4)
            .padding(.top, 4)
    }

    private func settingsRow(icon: String, tint: Color, title: String, subtitle: String) -> some View {
        GTCard(padding: 14) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(tint.opacity(0.18))
                        .frame(width: 38, height: 38)
                    Image(systemName: icon)
                        .foregroundStyle(tint)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }
}
