import Foundation

struct AppItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var bundleID: String

    var launchURL: URL {
        var c = URLComponents()
        c.scheme = "plainlauncher"
        c.host = "open"
        c.path = "/" + bundleID
        return c.url!
    }

    static func bundleID(from url: URL) -> String? {
        guard url.scheme == "plainlauncher", url.host() == "open" else { return nil }
        return url.pathComponents.last { $0 != "/" }
    }
}

struct AppList: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var apps: [AppItem]
}

struct Look: Codable, Hashable {
    enum Size: String, Codable, CaseIterable { case small, medium, large }
    enum Side: String, Codable, CaseIterable { case left, centre, right }
    enum Weight: String, Codable, CaseIterable { case light, regular, semibold }
    enum Ink: String, Codable, CaseIterable { case white, black }
    enum Face: String, Codable, CaseIterable { case plain, narrow, round, serif, mono }

    var size = Size.medium
    var side = Side.left
    var weight = Weight.regular
    var ink = Ink.white
    var lowercase = true
    var face = Face.plain

    init() {}

    /// Anything missing keeps its default, so an update never loses saved lists.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        size = (try? c.decode(Size.self, forKey: .size)) ?? size
        side = (try? c.decode(Side.self, forKey: .side)) ?? side
        weight = (try? c.decode(Weight.self, forKey: .weight)) ?? weight
        ink = (try? c.decode(Ink.self, forKey: .ink)) ?? ink
        lowercase = (try? c.decode(Bool.self, forKey: .lowercase)) ?? lowercase
        face = (try? c.decode(Face.self, forKey: .face)) ?? face
    }
}

struct Library: Codable, Hashable {
    var lists: [AppList]
    var look = Look()
    var place: Place?      // weather is off without one
    var showsEvent: Bool?  // optional, so libraries saved before it existed still load

    static let starter = Library(lists: [
        AppList(name: "Home", apps: ["com.apple.mobilephone", "com.apple.MobileSMS", "com.apple.camera",
                                     "com.apple.mobileslideshow", "com.apple.mobilesafari", "com.apple.mobilenotes"]
            .compactMap { id in Catalogue.apple.first { $0.bundleID == id } }
            .map { AppItem(name: $0.name, bundleID: $0.bundleID) })
    ])

    /// The shared container, set by PLAIN_GROUP in the build settings.
    static let group = Bundle.main.object(forInfoDictionaryKey: "PlainGroup") as? String ?? "group.com.example.plain"
    static let defaults = UserDefaults(suiteName: group) ?? .standard

    /// The list carried over from an earlier install, used until something is saved here.
    static var seed: Library? {
        guard let url = Bundle.main.url(forResource: "Seed", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Library.self, from: data)
    }

    static func load() -> Library {
        guard let data = defaults.data(forKey: "library"),
              let saved = try? JSONDecoder().decode(Library.self, from: data),
              !saved.lists.isEmpty else { return seed ?? starter }
        return saved
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) { Self.defaults.set(data, forKey: "library") }
    }
}

/// Apple's own apps. `scheme` is only the fallback if opening by bundle ID is refused.
enum Catalogue {
    struct Entry { let name, bundleID: String; let scheme: String? }

    static let apple: [Entry] = [
        .init(name: "App Store", bundleID: "com.apple.AppStore", scheme: "itms-apps://"),
        .init(name: "Books", bundleID: "com.apple.iBooks", scheme: "ibooks://"),
        .init(name: "Calculator", bundleID: "com.apple.calculator", scheme: "calc://"),
        .init(name: "Calendar", bundleID: "com.apple.mobilecal", scheme: "calshow://"),
        .init(name: "Camera", bundleID: "com.apple.camera", scheme: "camera://"),
        .init(name: "Clock", bundleID: "com.apple.mobiletimer", scheme: "clock-alarm://"),
        .init(name: "Contacts", bundleID: "com.apple.MobileAddressBook", scheme: "contacts://"),
        .init(name: "FaceTime", bundleID: "com.apple.facetime", scheme: "facetime://"),
        .init(name: "Files", bundleID: "com.apple.DocumentsApp", scheme: "shareddocuments://"),
        .init(name: "Find My", bundleID: "com.apple.findmy", scheme: "findmy://"),
        .init(name: "Fitness", bundleID: "com.apple.Fitness", scheme: "fitnessapp://"),
        .init(name: "Health", bundleID: "com.apple.Health", scheme: "x-apple-health://"),
        .init(name: "Home", bundleID: "com.apple.Home", scheme: "com.apple.home://"),
        .init(name: "Mail", bundleID: "com.apple.mobilemail", scheme: "message://"),
        .init(name: "Maps", bundleID: "com.apple.Maps", scheme: "maps://"),
        .init(name: "Messages", bundleID: "com.apple.MobileSMS", scheme: "messages://"),
        .init(name: "Music", bundleID: "com.apple.Music", scheme: "music://"),
        .init(name: "Notes", bundleID: "com.apple.mobilenotes", scheme: "mobilenotes://"),
        .init(name: "Passwords", bundleID: "com.apple.Passwords", scheme: nil),
        .init(name: "Phone", bundleID: "com.apple.mobilephone", scheme: "mobilephone://"),
        .init(name: "Photos", bundleID: "com.apple.mobileslideshow", scheme: "photos-redirect://"),
        .init(name: "Podcasts", bundleID: "com.apple.podcasts", scheme: "podcasts://"),
        .init(name: "Reminders", bundleID: "com.apple.reminders", scheme: "x-apple-reminderkit://"),
        .init(name: "Safari", bundleID: "com.apple.mobilesafari", scheme: "x-web-search://"),
        .init(name: "Settings", bundleID: "com.apple.Preferences", scheme: "App-prefs:"),
        .init(name: "Shortcuts", bundleID: "com.apple.shortcuts", scheme: "shortcuts://"),
        .init(name: "Voice Memos", bundleID: "com.apple.VoiceMemos", scheme: "voicememos://"),
        .init(name: "Wallet", bundleID: "com.apple.Passbook", scheme: "shoebox://"),
        .init(name: "Weather", bundleID: "com.apple.weather", scheme: "weather://"),
    ]

    static let otherSchemes = [
        "net.whatsapp.WhatsApp": "whatsapp://", "com.burbn.instagram": "instagram://",
        "com.spotify.client": "spotify://", "com.google.ios.youtube": "youtube://",
        "com.hammerandchisel.discord": "discord://", "com.toyopagroup.picaboo": "snapchat://",
        "com.google.Gmail": "googlegmail://", "com.google.Maps": "comgooglemaps://",
        "ph.telegra.Telegraph": "tg://", "com.anthropic.claude": "claude://",
    ]

    static func scheme(for bundleID: String) -> URL? {
        (apple.first { $0.bundleID == bundleID }?.scheme ?? otherSchemes[bundleID]).flatMap(URL.init(string:))
    }
}
