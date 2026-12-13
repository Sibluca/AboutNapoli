import Foundation

/// A collection to complete, with its progress.
struct Badge: Identifiable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let progress: Int
    let goal: Int

    var isUnlocked: Bool { progress >= goal }
    var fraction: Double { goal == 0 ? 0 : min(Double(progress) / Double(goal), 1) }
}

/// A zone in the Achievements: how many of its places you visited. It fills with color on the map.
struct ZoneProgress: Identifiable {
    let zone: Zone
    let visited: Int
    let total: Int

    var id: Zone { zone }

    /// Visits needed to become "Esploratore" of the zone.
    var goal: Int { min(3, max(total, 1)) }
    var isExplored: Bool { visited >= goal }
    var isStarted: Bool { visited > 0 }
    /// From 0 to 1: how much the zone is colored on the map.
    var level: Double { min(Double(visited) / Double(goal), 1) }
}

/// The achievements, computed from the visited places.
enum BadgeCatalog {
    /// The zones in city order: Naples first, then the surroundings and the islands.
    static func zones(visitedIDs: Set<String>, places: [Place]) -> [ZoneProgress] {
        Zone.allCases.compactMap { zone in
            let inZone = places.filter { $0.zone == zone }
            guard !inZone.isEmpty else { return nil }
            return ZoneProgress(zone: zone, visited: inZone.filter { visitedIDs.contains($0.id) }.count, total: inZone.count)
        }
    }

    /// The collections: the first discovery, the categories ("10 panorami", "Tutti i misteri"…)
    /// and "Napoletano onorario". Zones are not here: they live on the map.
    static func collections(visitedIDs: Set<String>, places: [Place]) -> [Badge] {
        let visited = places.filter { visitedIDs.contains($0.id) }
        var badges: [Badge] = []

        badges.append(Badge(
            id: "first",
            title: String(localized: "Prima scoperta"),
            detail: String(localized: "Visita il tuo primo posto"),
            symbol: "flag.fill",
            progress: visited.count,
            goal: 1
        ))

        for category in PlaceCategory.allCases {
            let total = places.filter { $0.category == category }.count
            guard total > 0 else { continue }
            let progress = visited.filter { $0.category == category }.count
            if category == .misteri {
                badges.append(Badge(
                    id: "cat-misteri",
                    title: String(localized: "Tutti i misteri"),
                    detail: String(localized: "Visita tutti i \(total) posti misteriosi"),
                    symbol: category.symbol,
                    progress: progress,
                    goal: total
                ))
            } else {
                let goal = category == .panorami ? min(10, total) : min(5, total)
                badges.append(Badge(
                    id: "cat-\(category.rawValue)",
                    title: "\(goal) \(category.badgeNoun)",
                    detail: String(localized: "Visita \(goal) \(category.badgeNoun)"),
                    symbol: category.symbol,
                    progress: progress,
                    goal: goal
                ))
            }
        }

        badges.append(Badge(
            id: "honorary",
            title: String(localized: "Napoletano onorario"),
            detail: String(localized: "Visita 25 posti"),
            symbol: "star.fill",
            progress: visited.count,
            goal: min(25, places.count)
        ))

        // Unlocked first, then the closest to the goal.
        return badges.sorted {
            if $0.isUnlocked != $1.isUnlocked { return $0.isUnlocked }
            return $0.fraction > $1.fraction
        }
    }
}
