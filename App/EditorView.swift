import EventKit
import SwiftUI

struct EditorView: View {
    @Binding var library: Library
    @State private var current: UUID?
    @State private var adding = false
    @State private var naming: Naming?
    @State private var draft = ""
    @State private var pickingCity = false
    @State private var calendarDenied = false
    @State private var extras = Extras()

    private enum Naming { case new, rename }

    private var index: Int { library.lists.firstIndex { $0.id == current } ?? 0 }

    var body: some View {
        NavigationStack {
            List {
                Section { Preview(apps: library.lists[index].apps, look: library.look, extras: extras) }
                    .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)

                Section {
                    ForEach($library.lists[index].apps) { $app in
                        TextField(app.bundleID, text: $app.name).submitLabel(.done)
                    }
                    .onMove { library.lists[index].apps.move(fromOffsets: $0, toOffset: $1) }
                    .onDelete { library.lists[index].apps.remove(atOffsets: $0) }
                    Button("Add apps", systemImage: "plus") { adding = true }
                } header: { Text("Apps") } footer: {
                    Text("Tap to rename, hold and drag to reorder, swipe to remove. The widget shows the first \(LauncherView.capacity(.medium, clock: true)) in medium, \(LauncherView.capacity(.large, clock: true)) in large and \(LauncherView.capacity(.tall, clock: true)) in extra large.")
                }

                Section("Also show") {
                    Button { pickingCity = true } label: {
                        LabeledContent("Weather", value: library.place?.name ?? "Off")
                    }
                    .foregroundStyle(Color.primary)
                    Toggle("Next calendar event", isOn: .init(get: { library.showsEvent == true }, set: setEvent))
                }

                Section("Look") {
                    choice("Size", $library.look.size)
                    choice("Side", $library.look.side)
                    choice("Weight", $library.look.weight)
                    Picker("Font", selection: $library.look.face) {
                        ForEach(Look.Face.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    choice("Text", $library.look.ink)
                    Toggle("Lowercase", isOn: $library.look.lowercase)
                }

                Section("Open apps without seeing Plain") {
                    Text("Hold the widget on your Home Screen and tap Edit Widget. Set App 1 to open the first app in your list, App 2 the second, and so on. Any you leave empty still open through Plain. If you reorder the list, update these to match.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(library.lists[index].name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { listMenu }
            }
            .task(id: [library.place?.name, library.showsEvent?.description]) { extras = await Extras.load(for: library) }
            .sheet(isPresented: $pickingCity) { CityView(place: $library.place) }
            .alert("Plain can't see your calendar", isPresented: $calendarDenied) {
                Button("OK") {}
            } message: { Text("Turn it on in Settings > Apps > Plain > Calendars.") }
            .sheet(isPresented: $adding) { AddAppsView(apps: $library.lists[index].apps) }
            .alert(naming == .rename ? "Rename list" : "New list",
                   isPresented: .init(get: { naming != nil }, set: { if !$0 { naming = nil } })) {
                TextField("Name", text: $draft)
                Button("Cancel", role: .cancel) {}
                Button("Save") { [naming] in commit(naming) }
            }
        }
    }

    private var listMenu: some View {
        Menu("Lists", systemImage: "list.bullet") {
            Picker("List", selection: .init(get: { library.lists[index].id }, set: { current = $0 })) {
                ForEach(library.lists) { Text($0.name).tag($0.id) }
            }
            Divider()
            Button("New list", systemImage: "plus") { draft = ""; naming = .new }
            Button("Rename", systemImage: "pencil") { draft = library.lists[index].name; naming = .rename }
            if library.lists.count > 1 {
                Button("Delete list", systemImage: "trash", role: .destructive) {
                    let gone = index
                    current = library.lists[gone == 0 ? 1 : 0].id
                    library.lists.remove(at: gone)
                }
            }
        }
    }

    private func setEvent(_ on: Bool) {
        guard on else { library.showsEvent = false; return }
        Task {
            if (try? await EKEventStore().requestFullAccessToEvents()) == true { library.showsEvent = true }
            else { calendarDenied = true }
        }
    }

    private func commit(_ action: Naming?) {
        let name = draft.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        if action == .rename {
            library.lists[index].name = name
        } else {
            let list = AppList(name: name, apps: [])
            library.lists.append(list)
            current = list.id
        }
    }

    private func choice<T: RawRepresentable & CaseIterable & Hashable>(_ title: String, _ value: Binding<T>) -> some View
    where T.RawValue == String, T.AllCases: RandomAccessCollection {
        LabeledContent(title) {
            Picker(title, selection: value) {
                ForEach(T.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
            }
            .pickerStyle(.segmented).frame(maxWidth: 230)
        }
    }
}

/// The widget over a few sample wallpapers. Tap the wallpaper to change it.
private struct Preview: View {
    let apps: [AppItem]
    let look: Look
    let extras: Extras
    @State private var wallpaper = 0

    private static let wallpapers: [[Color]] = [
        [.indigo, .blue, .teal], [.orange, .pink, .purple], [.black, .gray, .black], [.green, .mint, .yellow],
    ]

    var body: some View {
        GeometryReader { geo in
            LauncherView(apps: apps, look: look, showClock: true, extras: extras, shape: .large, canvas: geo.size)
        }
            .allowsHitTesting(false)
            .padding(18)
            .aspectRatio(0.95, contentMode: .fit)
            .padding(22)
            .background {
                LinearGradient(colors: Self.wallpapers[wallpaper], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            .clipShape(.rect(cornerRadius: 34))
            .contentShape(Rectangle())
            .onTapGesture { withAnimation { wallpaper = (wallpaper + 1) % Self.wallpapers.count } }
            .accessibilityLabel("Widget preview")
    }
}
