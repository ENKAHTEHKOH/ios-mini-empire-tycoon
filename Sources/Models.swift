import Foundation

struct Business: Identifiable, Codable {
    let id: String
    let name: String
    let icon: String
    let baseCost: Double
    let baseIncomePerSec: Double
    let baseUpkeepPerSec: Double
    let costMultiplier: Double
    var owned: Int = 0

    var currentCost: Double {
        baseCost * pow(costMultiplier, Double(owned))
    }

    var grossIncomePerSec: Double {
        baseIncomePerSec * Double(owned)
    }

    var upkeepPerSec: Double {
        baseUpkeepPerSec * Double(owned)
    }

    var netIncomePerSec: Double {
        grossIncomePerSec - upkeepPerSec
    }
}

struct MarketAsset: Identifiable, Codable {
    let id: String
    let ticker: String
    let name: String
    let isCrypto: Bool
    var price: Double
    var volatility: Double // e.g., 0.03 for stocks, 0.08 for crypto
    var sharesOwned: Double = 0
    var averageCost: Double = 0
    var priceHistory: [Double] = []

    var positionValue: Double {
        sharesOwned * price
    }

    var unrealizedPnL: Double {
        (price - averageCost) * sharesOwned
    }
}

struct LuxuryAsset: Identifiable, Codable {
    let id: String
    let name: String
    let category: String
    let icon: String
    let cost: Double
    var owned: Bool = false
}

struct SaveState: Codable {
    var balance: Double
    var tapPower: Double
    var efficiency: Double
    var businesses: [Business]
    var marketAssets: [MarketAsset]
    var luxuryAssets: [LuxuryAsset]
    var lastSavedAt: Date
    var marketEventText: String
    var marketEventMultiplier: Double
}