import Foundation
import Combine

@MainActor
final class TycoonEngine: ObservableObject {
    @Published var balance: Double = 250
    @Published var loanPrincipal: Double = 0
    @Published var tapPower: Double = 10
    @Published var efficiency: Double = 1.0
    @Published var offlineEarningsBanner: Double = 0
    @Published var isBankrupt: Bool = false

    @Published var macroPhase: MacroPhase = .stagnation
    @Published var ledger: FinancialLedger = FinancialLedger()
    @Published var newsFeed: [NewsItem] = [
        NewsItem(headline: "Markets open steady. Corporate credit lines active.")
    ]

    @Published var businesses: [Business] = VerticalCatalog.starterBusinesses
    @Published var executives: [Executive] = VerticalCatalog.starterExecutives
    @Published var marketAssets: [MarketAsset] = Phase3Catalog.expandedMarkets
    @Published var rivals: [RivalCorporation] = Phase3Catalog.starterRivals

    @Published var luxuryAssets: [LuxuryAsset] = [
        LuxuryAsset(id: "car1", name: "Classic Coupe", category: "Garage", icon: "car.side.fill", cost: 45_000),
        LuxuryAsset(id: "home1", name: "City Penthouse", category: "Real Estate", icon: "building.2.fill", cost: 350_000),
        LuxuryAsset(id: "yacht1", name: "Coastal Yacht", category: "Harbor", icon: "ferry.fill", cost: 1_500_000),
        LuxuryAsset(id: "jet1", name: "Private Jet", category: "Hangar", icon: "airplane.circle.fill", cost: 6_500_000),
        LuxuryAsset(id: "island1", name: "Private Island", category: "Endgame", icon: "sun.horizon.fill", cost: 25_000_000)
    ]

    private let saveKey = "mini_empire_tycoon_p3_save"
    private var lastTick: Date = Date()
    private var tickCount: Int = 0
    private var loopCancellable: AnyCancellable?

    // MARK: - Supply Chain DAG Evaluation
    func isIntegrated(_ vertical: BusinessVertical) -> Bool {
        guard let upstream = vertical.upstreamDependency else { return true }
        return businesses.contains { $0.vertical == upstream && $0.owned > 0 }
    }

    func effectiveUpkeep(for biz: Business) -> Double {
        let base = biz.upkeepPerSec * macroPhase.upkeepMultiplier
        let supplyPenalty = isIntegrated(biz.vertical) ? 1.0 : 1.35
        let execDiscount = max(0.5, 1.0 - totalUpkeepDiscount)
        return base * supplyPenalty * execDiscount
    }

    // MARK: - Executive Modifier Rollups
    var totalDemandBonus: Double {
        executives.filter(\.hired).reduce(0) { $0 + $1.demandBonus }
    }

    var totalUpkeepDiscount: Double {
        executives.filter(\.hired).reduce(0) { $0 + $1.upkeepDiscount }
    }

    var totalLoanRateDiscount: Double {
        executives.filter(\.hired).reduce(0) { $0 + $1.loanRateDiscount }
    }

    var totalExecutiveSalariesPerSec: Double {
        executives.filter(\.hired).reduce(0) { $0 + $1.salaryPerSec }
    }

    // MARK: - Computed Financials & Valuation Tier
    var grossIncomePerSec: Double {
        businesses.reduce(0) { $0 + $1.grossIncomePerSec } * macroPhase.demandMultiplier * (1.0 + totalDemandBonus)
    }

    var totalUpkeepPerSec: Double {
        businesses.reduce(0) { $0 + effectiveUpkeep(for: $1) } + totalExecutiveSalariesPerSec
    }

    var loanInterestPerSec: Double {
        let effAPR = max(0.02, macroPhase.baseLoanRateAPR - totalLoanRateDiscount)
        return loanPrincipal * (effAPR / 120.0)
    }

    var netIncomePerSec: Double {
        grossIncomePerSec - totalUpkeepPerSec - loanInterestPerSec
    }

    var portfolioValue: Double {
        marketAssets.reduce(0) { $0 + $1.positionValue }
    }

    var luxuryValue: Double {
        luxuryAssets.filter(\.owned).reduce(0) { $0 + $1.cost }
    }

    var totalAssets: Double {
        max(0, balance) + portfolioValue + luxuryValue
    }

    var equity: Double {
        totalAssets - loanPrincipal
    }

    var netWorth: Double {
        balance + portfolioValue + luxuryValue - loanPrincipal
    }

    var valuationTier: ValuationTier {
        ValuationTier.tier(for: netWorth)
    }

    var debtToEquityRatio: Double {
        guard equity > 0 else { return loanPrincipal > 0 ? 99.9 : 0 }
        return loanPrincipal / equity
    }

    var maxCreditLine: Double {
        max(5_000, totalAssets * valuationTier.creditMultiplier)
    }

    var availableCredit: Double {
        max(0, maxCreditLine - loanPrincipal)
    }

    init() {
        loadState()
        startLoop()
    }

    // MARK: - Player Actions
    func tapToEarn() {
        let earned = tapPower * efficiency
        balance += earned
        ledger.quarterlyRevenue += earned
        efficiency = max(0.20, efficiency - 0.06)
        Haptics.light()
        saveState()
    }

    func drawLoan(amount: Double) {
        guard amount > 0, amount <= availableCredit else {
            Haptics.error()
            return
        }
        loanPrincipal += amount
        balance += amount
        postNews("Drew \(fmt(amount)) credit line at \(Int(macroPhase.baseLoanRateAPR * 100))% APR.")
        Haptics.medium()
        saveState()
    }

    func repayLoan(amount: Double) {
        let pay = min(amount, loanPrincipal, max(0, balance))
        guard pay > 0 else {
            Haptics.error()
            return
        }
        loanPrincipal -= pay
        balance -= pay
        postNews("Repaid \(fmt(pay)) of corporate debt.")
        Haptics.success()
        saveState()
    }

    func hireExecutive(id: String) {
        guard let i = executives.firstIndex(where: { $0.id == id }),
              !executives[i].hired,
              balance >= executives[i].hireCost else {
            Haptics.error()
            return
        }
        balance -= executives[i].hireCost
        executives[i].hired = true
        postNews("HIRED \(executives[i].role): \(executives[i].effectSummary)")
        Haptics.success()
        saveState()
    }

    func buyBusiness(id: String) {
        guard let i = businesses.firstIndex(where: { $0.id == id }) else { return }
        let cost = businesses[i].currentCost
        guard balance >= cost else {
            Haptics.error()
            return
        }
        balance -= cost
        businesses[i].owned += 1
        postNews("Acquired \(businesses[i].name) #\(businesses[i].owned).")
        Haptics.success()
        saveState()
    }

    func buyMarketAsset(id: String, dollarAmount: Double) {
        guard let i = marketAssets.firstIndex(where: { $0.id == id }),
              dollarAmount > 0, balance >= dollarAmount else {
            Haptics.error()
            return
        }
        let price = marketAssets[i].price
        let sharesBought = dollarAmount / price
        let oldCost = marketAssets[i].sharesOwned * marketAssets[i].averageCost

        marketAssets[i].sharesOwned += sharesBought
        marketAssets[i].averageCost = (oldCost + dollarAmount) / marketAssets[i].sharesOwned
        balance -= dollarAmount
        Haptics.success()
        saveState()
    }

    func sellAllMarketAsset(id: String) {
        guard let i = marketAssets.firstIndex(where: { $0.id == id }),
              marketAssets[i].sharesOwned > 0 else { return }
        let proceeds = marketAssets[i].positionValue
        let profit = marketAssets[i].unrealizedPnL
        balance += proceeds
        if profit > 0 { ledger.quarterlyRevenue += profit }
        marketAssets[i].sharesOwned = 0
        marketAssets[i].averageCost = 0
        postNews("Sold \(marketAssets[i].ticker) for \(fmt(proceeds)) (P&L: \(fmtSigned(profit))).")
        Haptics.medium()
        saveState()
    }

    func buyLuxuryAsset(id: String) {
        guard let i = luxuryAssets.firstIndex(where: { $0.id == id }),
              !luxuryAssets[i].owned,
              balance >= luxuryAssets[i].cost else {
            Haptics.error()
            return
        }
        balance -= luxuryAssets[i].cost
        luxuryAssets[i].owned = true
        postNews("Vault acquired: \(luxuryAssets[i].name)!")
        Haptics.success()
        saveState()
    }

    func dismissOfflineBanner() {
        offlineEarningsBanner = 0
    }

    // MARK: - Deterministic Simulation Loop
    private func startLoop() {
        lastTick = Date()
        loopCancellable = Timer.publish(every: 0.25, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in
                guard let self else { return }
                let delta = now.timeIntervalSince(self.lastTick)
                self.lastTick = now
                guard delta > 0 else { return }

                // 1. Apply Double-Entry Cashflow
                let rev = self.grossIncomePerSec * delta
                let upk = self.totalUpkeepPerSec * delta
                let interest = self.loanInterestPerSec * delta

                self.ledger.quarterlyRevenue += rev
                self.ledger.quarterlyUpkeep += upk
                self.ledger.quarterlyInterest += interest
                self.balance += (rev - upk - interest)
                self.isBankrupt = self.netWorth < -5_000

                // 2. Recover Click Efficiency
                if self.efficiency < 1.0 {
                    self.efficiency = min(1.0, self.efficiency + 0.08 * delta)
                }

                // 3. Periodic System Ticks
                self.tickCount += 1

                if self.tickCount % 8 == 0 {
                    self.tickMarkets()
                }
                if self.tickCount % 40 == 0 {
                    self.tickRivals()
                }
                if self.tickCount % 240 == 0 {
                    self.settleQuarterAndTax()
                }
                if self.tickCount % 360 == 0 {
                    self.shiftMacroCycle()
                }
                // Every ~45s (180 ticks): Random Operational Shock
                if self.tickCount % 180 == 0 && self.netWorth > 5_000 {
                    self.triggerOperationalShock()
                }
            }
    }

    private func tickMarkets() {
        let volMult = macroPhase.volatilityMultiplier
        for i in marketAssets.indices {
            let vol = marketAssets[i].volatility * volMult
            let pctChange = Double.random(in: -vol...vol)
            let newPrice = max(1.0, marketAssets[i].price * (1.0 + pctChange))
            marketAssets[i].price = newPrice
            marketAssets[i].priceHistory.append(newPrice)
            if marketAssets[i].priceHistory.count > 20 {
                marketAssets[i].priceHistory.removeFirst()
            }
        }
    }

    private func tickRivals() {
        for i in rivals.indices {
            let growth = (macroPhase == .recession ? -0.01 : 0.025) * macroPhase.demandMultiplier
            rivals[i].valuation = max(50_000, rivals[i].valuation * (1.0 + growth))

            if Double.random(in: 0...1) < rivals[i].aggression * 0.25 {
                let actions = [
                    "Bidding on commercial land",
                    "Issuing corporate bonds",
                    "Launching rival product line",
                    "Undercutting sector prices"
                ]
                if let action = actions.randomElement() {
                    rivals[i].lastAction = action
                    postNews("RIVAL [\(rivals[i].name)]: \(action).")
                }
            }
        }
    }

    private func settleQuarterAndTax() {
        let tax = ledger.estimatedTaxDue
        balance -= tax
        let q = ledger.quarterNumber
        ledger.resetForNextQuarter(taxPaid: tax)
        if tax > 0 {
            postNews("Q\(q) Closed: Paid \(fmt(tax)) corporate tax (21%).")
        } else {
            postNews("Q\(q) Closed: No tax due (net operating loss).")
        }
        saveState()
    }

    private func shiftMacroCycle() {
        let next = MacroPhase.allCases.filter { $0 != macroPhase }.randomElement() ?? .stagnation
        macroPhase = next
        postNews("MACRO SHIFT: Economy entered \(next.rawValue) (\(next.summary))")
        saveState()
    }

    private func postNews(_ headline: String) {
        newsFeed.insert(NewsItem(headline: headline), at: 0)
        if newsFeed.count > 8 {
            newsFeed.removeLast()
        }
    }

    private func triggerOperationalShock() {
        guard let shock = Phase4Catalog.shocks.randomElement() else { return }
        let delta = (max(0, balance) * shock.cashImpactPct) + (shock.isPositive ? shock.flatCost : -shock.flatCost)
        balance += delta
        if delta > 0 {
            ledger.quarterlyRevenue += delta
        } else {
            ledger.quarterlyUpkeep += abs(delta)
        }
        postNews("SHOCK [\(shock.title)]: \(shock.description) (\(fmtSigned(delta)))")
        if shock.isPositive { Haptics.success() } else { Haptics.error() }
        saveState()
    }

    // MARK: - Persistence
    func saveState() {
        let state = SaveState(
            balance: balance,
            loanPrincipal: loanPrincipal,
            tapPower: tapPower,
            efficiency: efficiency,
            macroPhase: macroPhase,
            ledger: ledger,
            newsFeed: newsFeed,
            businesses: businesses,
            marketAssets: marketAssets,
            luxuryAssets: luxuryAssets,
            lastSavedAt: Date(),
            executives: executives,
            rivals: rivals
        )
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    private func loadState() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let state = try? JSONDecoder().decode(SaveState.self, from: data) else { return }
        balance = state.balance
        loanPrincipal = state.loanPrincipal
        tapPower = state.tapPower
        efficiency = state.efficiency
        macroPhase = state.macroPhase
        ledger = state.ledger
        newsFeed = state.newsFeed
        businesses = state.businesses
        executives = state.executives
        marketAssets = state.marketAssets
        luxuryAssets = state.luxuryAssets
        rivals = state.rivals

        let elapsed = Date().timeIntervalSince(state.lastSavedAt)
        if elapsed > 3 && netIncomePerSec != 0 {
            let capped = min(elapsed, 86_400)
            let earned = netIncomePerSec * capped
            balance += earned
            offlineEarningsBanner = earned
        }
    }

    func resetGame() {
        UserDefaults.standard.removeObject(forKey: saveKey)
        balance = 250
        loanPrincipal = 0
        tapPower = 10
        efficiency = 1.0
        macroPhase = .stagnation
        ledger = FinancialLedger()
        newsFeed = [NewsItem(headline: "Empire reset. Markets open steady.")]
        offlineEarningsBanner = 0
        isBankrupt = false
        for i in businesses.indices { businesses[i].owned = 0 }
        for i in executives.indices { executives[i].hired = false }
        rivals = Phase3Catalog.starterRivals
        marketAssets = Phase3Catalog.expandedMarkets
        for i in luxuryAssets.indices { luxuryAssets[i].owned = false }
    }
}