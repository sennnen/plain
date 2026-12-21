import SwiftUI

struct CityView: View {
    @Binding var place: Place?
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var found: [(label: String, place: Place)] = []
    @State private var failed = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(found, id: \.place) { hit in
                    Button(hit.label) { place = hit.place; dismiss() }.foregroundStyle(Color.primary)
                }
                if failed { Text("City search isn't available right now.").foregroundStyle(.secondary) }
                if place != nil { Button("Turn weather off", role: .destructive) { place = nil; dismiss() } }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "City")
            .navigationTitle("Weather").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .task(id: query) {
                failed = false
                let name = query.trimmingCharacters(in: .whitespaces)
                guard name.count > 1 else { found = []; return }
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                do { let hits = try await Weather.cities(name); if !Task.isCancelled { found = hits } }
                catch { if !Task.isCancelled { found = []; failed = true } }
            }
        }
    }
}
