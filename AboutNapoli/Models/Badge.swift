import Foundation

/// Un badge da collezionare, con il suo avanzamento.
struct Badge: Identifiable, Hashable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let progress: Int
    let goal: Int

    var isUnlocked: Bool { progress >= goal }
    var fraction: Double { goal == 0 ? 0 : min(Double(progress) / Double(goal), 1) }
}

/// Una zona nei Traguardi: quanti dei suoi posti hai visitato. Sulla mappa si colora man mano.
struct ZoneProgress: Identifiable, Hashable {
    let zone: Zone
    let visited: Int
    let total: Int

    var id: Zone { zone }

    /// Visite che servono per diventare "Esploratore" della zona.
    var goal: Int { min(3, max(total, 1)) }
    var isExplored: Bool { visited >= goal }
    var isStarted: Bool { visited > 0 }
    /// Da 0 a 1: quanto è colorata la zona sulla mappa.
    var level: Double { min(Double(visited) / Double(goal), 1) }
}

/// I traguardi dell'app, calcolati dai posti visitati.
enum BadgeCatalog {
    /// Le zone, nell'ordine della città: prima Napoli, poi i dintorni e le isole.
    static func zones(visitedIDs: Set<String>, places: [Place]) -> [ZoneProgress] {
        Zone.allCases.compactMap { zone in
            let inZone = places.filter { $0.zone == zone }
            guard !inZone.isEmpty else { return nil }
            return ZoneProgress(zone: zone, visited: inZone.filter { visitedIDs.contains($0.id) }.count, total: inZone.count)
        }
    }

    /// Le collezioni: la prima scoperta, le categorie ("10 panorami", "Tutti i misteri"…) e "Napoletano onorario".
    /// Le zone non ci sono: stanno sulla mappa.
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

        // Prima quelli sbloccati, poi i più vicini al traguardo.
        return badges.sorted {
            if $0.isUnlocked != $1.isUnlocked { return $0.isUnlocked }
            return $0.fraction > $1.fraction
        }
    }
}
