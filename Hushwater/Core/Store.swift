import Foundation

struct CatchRecord: Codable {
    var count = 0
    var best: Double = 0
}

struct SaveData: Codable {
    var skipper = "Skipper"
    var hat = 1
    var onboarded = false
    var scales = 30
    var xp = 0
    var catches: [String: CatchRecord] = [:]
    var released = 0
    var traded = 0
    var deepest: Double = 0
    var rods: [Int] = [1]
    var rod = 1
    var stages: [String: Int] = [:]
    var claimed: [String] = []
    var lessons: [String] = []
    var restMinutes = 0
    var sound = true
    var haptics = true

    var totalCatches: Int { catches.values.reduce(0) { $0 + $1.count } }
    var level: Int { Int((Double(xp) / 40).squareRoot()) + 1 }
    var restoredCount: Int { stages.values.filter { $0 >= 2 }.count }

    var levelProgress: Double {
        let floor = 40 * (level - 1) * (level - 1)
        let ceiling = 40 * level * level
        return Double(xp - floor) / Double(ceiling - floor)
    }

    var title: String {
        switch level {
        case ..<3: return "Newcomer"
        case 3..<5: return "Deckhand"
        case 5..<8: return "Line Keeper"
        case 8..<12: return "Pier Warden"
        default: return "Quiet Master"
        }
    }
}

/// Everything lives on the device, in UserDefaults. Nothing is sent anywhere.
@MainActor
final class Store {
    static let shared = Store()
    private let key = "hushwater.save.v1"

    var data: SaveData {
        didSet { persist() }
    }

    private init() {
        if let raw = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(SaveData.self, from: raw) {
            data = saved
        } else {
            data = SaveData()
        }
    }

    func persist() {
        if let raw = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(raw, forKey: key)
        }
    }

    func reset() {
        data = SaveData()
    }

    func stage(_ place: Place) -> Int {
        place.costs.isEmpty ? 2 : (data.stages[place.id] ?? 0)
    }

    func isRestored(_ id: String) -> Bool {
        (data.stages[id] ?? 0) >= 2
    }

    /// Returns true when the species is new to the library.
    func record(_ species: Species, length: Double, depth: Double) -> Bool {
        var entry = data.catches[species.id] ?? CatchRecord()
        let isNew = entry.count == 0
        entry.count += 1
        entry.best = max(entry.best, length)
        data.catches[species.id] = entry
        data.deepest = max(data.deepest, depth)
        return isNew
    }

    func spend(_ amount: Int) -> Bool {
        guard data.scales >= amount else { return false }
        data.scales -= amount
        return true
    }
}
