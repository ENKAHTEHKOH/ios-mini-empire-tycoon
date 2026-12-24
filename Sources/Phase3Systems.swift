import Foundation

// MARK: - Valuation Tiers (Progression Gatekeeping)
enum ValuationTier: String, Codable, CaseIterable {
    case startup = "Startup"
    case regional = "Regional Player"
    case national = "National Tycoon"
    case global = "Global Monopoly"
    case trillionaire = "Trillionaire"

    var minNetWorth: Double {
        switch self {
        case .startup: return 0
        case .regional: return 50_000
        case .national: return 1_000_000
        case .global: return 50_000_000
        case .trillionaire: return 1_000_000_000_000
        }
    }

    var creditMultiplier: Double {
        switch self {
        case .startup: return 1.5
        case .regional: return 2.0
        case .national: return 3.0
        case .global: return 4.5
        case .trillionaire: return 10.0
        }
    }

    static func tier(for netWorth: Double) -> ValuationTier {
        for tier in ValuationTier.allCases.reversed() {
            if netWorth >= tier.minNetWorth {
                return tier
            }
        }
        return .startup
    }
}

// MARK: - Utility-Based AI Rival Corporations
struct RivalCorporation: Identifiable, Codable {
    let id: String
    let name: String
    let sector: String
    var valuation: Double
    let aggression: Double // 0.0 to 1.0 (chance to undercut/acquire)
    var lastAction: String = "Expanding market share"
}

enum Phase3Catalog {
    static let expandedMarkets: [MarketAsset] = [
        // Equities
        MarketAsset(id: "pine", ticker: "PINE", name: "Pineapple Corp", isCrypto: false, price: 145, volatility: 0.025, priceHistory: [142, 143, 145]),
        MarketAsset(id: "mykr", ticker: "MYKR", name: "Mykrosofft", isCrypto: false, price: 320, volatility: 0.02, priceHistory: [315, 318, 320]),
        MarketAsset(id: "solv", ticker: "SOLV", name: "Solvay Energy", isCrypto: false, price: 78, volatility: 0.035, priceHistory: [76, 77, 78]),
        // Commodities
        MarketAsset(id: "gold", ticker: "XAU", name: "Gold Futures", isCrypto: false, price: 2_650, volatility: 0.015, priceHistory: [2_620, 2_635, 2_650]),
        MarketAsset(id: "oil", ticker: "WTI", name: "Crude Oil", isCrypto: false, price: 74, volatility: 0.045, priceHistory: [71, 72.5, 74]),
        MarketAsset(id: "lith", ticker: "LITH", name: "Lithium Spot", isCrypto: false, price: 112, volatility: 0.05, priceHistory: [108, 110, 112]),
        // Crypto
        MarketAsset(id: "btcx", ticker: "BTCX", name: "BitCoinX", isCrypto: true, price: 62_000, volatility: 0.07, priceHistory: [60_500, 61_200, 62_000]),
        MarketAsset(id: "ethx", ticker: "ETHX", name: "EtherX", isCrypto: true, price: 3_100, volatility: 0.085, priceHistory: [2_980, 3_050, 3_100])
    ]

    static let starterRivals: [RivalCorporation] = [
        RivalCorporation(id: "apex", name: "Apex Conglomerate", sector: "Industrial & Energy", valuation: 250_000, aggression: 0.35),
        RivalCorporation(id: "meridian", name: "Meridian Capital", sector: "Finance & Banking", valuation: 750_000, aggression: 0.50),
        RivalCorporation(id: "vanguard", name: "Vanguard Labs", sector: "Tech & IP", valuation: 1_500_000, aggression: 0.65)
    ]
}