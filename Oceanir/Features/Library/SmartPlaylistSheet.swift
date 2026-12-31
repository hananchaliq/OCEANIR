import SwiftUI

/// Smart Playlist Builder & Playlist Folder Manager.
struct SmartPlaylistSheet: View {
    @Environment(SmartLibraryStore.self) private var smartLibrary
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var selectedRule: SmartPlaylistRuleKind = .topPlayed
    @State private var keyword = ""
    @State private var limit = 50

    var body: some View {
        NavigationStack {
            Form {
                Section("Detail Smart Playlist") {
                    TextField("Nama Smart Playlist", text: $name)
                    Picker("Aturan Otomatis", selection: $selectedRule) {
                        ForEach(SmartPlaylistRuleKind.allCases) { rule in
                            Text(rule.displayName).tag(rule)
                        }
                    }
                    if selectedRule == .artistContains || selectedRule == .titleContains {
                        TextField("Kata kunci (mis. Nadin, Lo-Fi)", text: $keyword)
                    }
                    Stepper("Maksimal \(limit) lagu", value: $limit, in: 10...200, step: 10)
                }
            }
            .navigationTitle("Buat Smart Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Batal") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Simpan") {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        smartLibrary.addSmartPlaylist(
                            SmartPlaylistDefinition(
                                name: trimmed,
                                rule: selectedRule,
                                keyword: keyword,
                                limit: limit
                            )
                        )
                        Haptics.medium()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
