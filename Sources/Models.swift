import Foundation

// MARK: - Macro Economy Finite State Machine
enum MacroPhase: String, Codable, CaseIterable {
    case boom = "Boom"
    case stagnation = "Stagnation"
    case recession = "Recession"
    case hyperinflation = "Hyperinflation"

    var demandMultiplier: Double {
        switch self {
        case .boom: return 1.35
        case .stagnation: return 1.00
        case .recession: return 0.70
        case .hyperinflation: return 1.15
        }
    }

    var upkeepMultiplier: Double {
        switch self {
        case .boom: return 1.00
        case .stagnation: return 1.05
        case .recession: return 1.10
        case .hyperinflation: return 1.45
        }
    }

    var baseLoanRateAPR: Double {
        switch self {
        case .boom: return 0.06
        case .stagnation: return 0.08
        case .recession: return 0.12
        case .hyperinflation: return 0.22
        }
    }

    var volatilityMultiplier: Double {
        switch self {
        case .boom: return 1.0
        case .stagnation: return 0.8
        case .recession: return 1.6
        case .hyperinflation: return 2.2
        }
    }

    var summary: String {
        switch self {
        case .boom: return "+35% Demand • Low Rates"
        case .stagnation: return "Flat Demand • Moderate Rates"
        case .recession: return "-30% Demand • High Volatility"
        case .hyperinflation: return "+45% Upkeep • 22% APR Loans"
        }
    }
}

// MARK: - Double-Entry Accounting Ledger (Quarterly P&L)
struct FinancialLedger: Codable {
    var quarterlyRevenue: Double = 0
    var quarterlyUpkeep: Double = 0
    var quarterlyInterest: Double = 0
    var quarterlyTaxPaid: Double = 0
    var corporateTaxRate: Double = 0.21 // 21% statutory corporate rate
    var quarterNumber: Int = 1

    var operatingProfit: Double {
        quarterlyRevenue - quarterlyUpkeep - quarterlyInterest
    }

    var estimatedTaxDue: Double {
        max(0, operatingProfit * corporateTaxRate)
    }

    var netIncome: Double {
        operatingProfit - estimatedTaxDue
    }

    mutating func resetForNextQuarter(taxPaid: Double) {
        quarterlyTaxPaid = taxPaid
        quarterlyRevenue = 0
        quarterlyUpkeep = 0
        quarterlyInterest = 0
        quarterNumber += 1
    }
}

// MARK: - Live News Ticker Item
struct NewsItem: Identifiable, Codable {
    let id: UUID
    let headline: String
    let timestamp: Date

    init(headline: String, timestamp: Date = Date()) {
        self.id = UUID()
        self.headline = headline
        self.timestamp = timestamp
    }
}

// MARK: - Existing Core Assets
struct Business: Identifiable, Codable {
    let id: String
    let name: String
    let icon: String
    let vertical: BusinessVertical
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
}

struct MarketAsset: Identifiable, Codable {
    let id: String
    let ticker: String
    let name: String
    let isCrypto: Bool
    var price: Double
    var volatility: Double
    var sharesOwned: Double = 0
    var averageCost: Double = 0
    var priceHistory: [Double] = []

    var positionValue: Double { sharesOwned * price }
    var unrealizedPnL: Double { (price - averageCost) * sharesOwned }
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
    var loanPrincipal: Double
    var tapPower: Double
    var efficiency: Double
    var macroPhase: MacroPhase
    var ledger: FinancialLedger
    var newsFeed: [NewsItem]
    var businesses: [Business]
    var marketAssets: [MarketAsset]
    var luxuryAssets: [LuxuryAsset]
    var lastSavedAt: Date
    var executives: [Executive]
    var rivals: [RivalCorporation]
}