import Foundation

// MARK: - Operational Shocks (Risk & Friction Events)
struct OperationalShock {
    let title: String
    let description: String
    let cashImpactPct: Double   // e.g., -0.05 = lose 5% cash
    let flatCost: Double
    let isPositive: Bool
}

enum Phase4Catalog {
    static let shocks: [OperationalShock] = [
        OperationalShock(title: "Cyberattack", description: "Ransomware hit IT systems", cashImpactPct: -0.04, flatCost: 2_500, isPositive: false),
        OperationalShock(title: "Worker Strike", description: "Operations halted temporarily", cashImpactPct: -0.03, flatCost: 1_500, isPositive: false),
        OperationalShock(title: "Antitrust Fine", description: "Regulatory penalty levied", cashImpactPct: -0.05, flatCost: 5_000, isPositive: false),
        OperationalShock(title: "Supply Bottleneck", description: "Port congestion raised freight costs", cashImpactPct: -0.02, flatCost: 1_000, isPositive: false),
        OperationalShock(title: "Gov. Tender Won", description: "Secured federal infrastructure contract", cashImpactPct: 0.06, flatCost: 5_000, isPositive: true),
        OperationalShock(title: "Patent Licensing Deal", description: "Rival licensed your IP portfolio", cashImpactPct: 0.05, flatCost: 3_500, isPositive: true)
    ]
}

// MARK: - Endgame Mega-Projects (Prestige Sinks)
struct MegaProject: Identifiable, Codable {
    let id: String
    let name: String
    let cost: Double
    let legacyBonus: Double // e.g., 0.50 = +50% permanent global revenue
    var completed: Bool = false
}

extension Phase4Catalog {
    static let megaProjects: [MegaProject] = [
        MegaProject(id: "space", name: "Orbital Space Program", cost: 50_000_000, legacyBonus: 0.50),
        MegaProject(id: "smartcity", name: "Autonomous Smart City", cost: 250_000_000, legacyBonus: 1.00),
        MegaProject(id: "fusion", name: "Global Fusion Grid", cost: 1_000_000_000, legacyBonus: 2.00)
    ]
}