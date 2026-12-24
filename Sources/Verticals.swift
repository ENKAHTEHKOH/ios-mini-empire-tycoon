import Foundation

// MARK: - 8 Core Business Verticals
enum BusinessVertical: String, Codable, CaseIterable, Identifiable {
    case retail = "Retail & Service"
    case industrial = "Industrial & Mfg"
    case energy = "Energy & Extraction"
    case logistics = "Transport & Logistics"
    case realEstate = "Real Estate"
    case finance = "Finance & Banking"
    case tech = "Tech, Media & IP"
    case conglomerate = "Conglomerate"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .retail: return "storefront.fill"
        case .industrial: return "gearshape.2.fill"
        case .energy: return "bolt.fill"
        case .logistics: return "shippingbox.fill"
        case .realEstate: return "building.2.fill"
        case .finance: return "building.columns.fill"
        case .tech: return "cpu.fill"
        case .conglomerate: return "globe.americas.fill"
        }
    }

    /// Supply Chain DAG: Which upstream vertical feeds this one?
    var upstreamDependency: BusinessVertical? {
        switch self {
        case .industrial: return .energy
        case .logistics: return .industrial
        case .retail: return .logistics
        case .tech: return .energy
        default: return nil
        }
    }
}

// MARK: - C-Suite Executives (Strategy / Modifier Pattern)
struct Executive: Identifiable, Codable {
    let id: String
    let role: String        // CEO, CFO, CTO, COO
    let name: String
    let hireCost: Double
    let salaryPerSec: Double
    let effectSummary: String
    let demandBonus: Double
    let upkeepDiscount: Double
    let loanRateDiscount: Double
    let tapBonus: Double
    var hired: Bool = false
}

enum VerticalCatalog {
    static let starterBusinesses: [Business] = [
        // 1. Retail & Service
        Business(id: "cafe", name: "Coffee Cart", icon: "cup.and.saucer.fill", vertical: .retail, baseCost: 25, baseIncomePerSec: 3.5, baseUpkeepPerSec: 0.9, costMultiplier: 1.24),
        Business(id: "dealer", name: "Car Dealership", icon: "car.fill", vertical: .retail, baseCost: 2_500, baseIncomePerSec: 190, baseUpkeepPerSec: 60, costMultiplier: 1.29),
        // 2. Industrial & Manufacturing
        Business(id: "factory", name: "Assembly Plant", icon: "gearshape.2.fill", vertical: .industrial, baseCost: 12_000, baseIncomePerSec: 950, baseUpkeepPerSec: 340, costMultiplier: 1.31),
        // 3. Energy & Extraction
        Business(id: "solar", name: "Solar Farm", icon: "sun.max.fill", vertical: .energy, baseCost: 30_000, baseIncomePerSec: 2_200, baseUpkeepPerSec: 700, costMultiplier: 1.32),
        // 4. Transport & Logistics
        Business(id: "trucking", name: "Trucking Fleet", icon: "truck.box.fill", vertical: .logistics, baseCost: 65_000, baseIncomePerSec: 4_800, baseUpkeepPerSec: 1_650, costMultiplier: 1.33),
        // 5. Real Estate & Construction
        Business(id: "office", name: "Office Tower", icon: "building.2.fill", vertical: .realEstate, baseCost: 180_000, baseIncomePerSec: 12_500, baseUpkeepPerSec: 3_500, costMultiplier: 1.34),
        // 6. Finance & Banking
        Business(id: "bank", name: "Commercial Bank", icon: "building.columns.fill", vertical: .finance, baseCost: 450_000, baseIncomePerSec: 32_000, baseUpkeepPerSec: 9_800, costMultiplier: 1.36),
        // 7. Tech, Media & IP
        Business(id: "studio", name: "Software Studio", icon: "cpu.fill", vertical: .tech, baseCost: 900_000, baseIncomePerSec: 68_000, baseUpkeepPerSec: 16_000, costMultiplier: 1.37),
        // 8. Conglomerate & Holding
        Business(id: "holding", name: "Holding Company", icon: "globe.americas.fill", vertical: .conglomerate, baseCost: 2_500_000, baseIncomePerSec: 185_000, baseUpkeepPerSec: 52_000, costMultiplier: 1.40)
    ]

    static let starterExecutives: [Executive] = [
        Executive(id: "ceo", role: "CEO", name: "Chief Executive", hireCost: 15_000, salaryPerSec: 12, effectSummary: "+15% Revenue • +50% Tap", demandBonus: 0.15, upkeepDiscount: 0, loanRateDiscount: 0, tapBonus: 0.50),
        Executive(id: "cfo", role: "CFO", name: "Chief Financial", hireCost: 25_000, salaryPerSec: 18, effectSummary: "-3% Loan APR • -10% Upkeep", demandBonus: 0, upkeepDiscount: 0.10, loanRateDiscount: 0.03, tapBonus: 0),
        Executive(id: "coo", role: "COO", name: "Chief Operating", hireCost: 40_000, salaryPerSec: 25, effectSummary: "-20% Operating Upkeep", demandBonus: 0, upkeepDiscount: 0.20, loanRateDiscount: 0, tapBonus: 0),
        Executive(id: "cto", role: "CTO", name: "Chief Technology", hireCost: 75_000, salaryPerSec: 40, effectSummary: "+25% Revenue • +100% Tap", demandBonus: 0.25, upkeepDiscount: 0, loanRateDiscount: 0, tapBonus: 1.0)
    ]
}