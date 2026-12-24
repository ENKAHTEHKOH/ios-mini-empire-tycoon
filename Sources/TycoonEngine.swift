import Foundation
import Combine

@MainActor
final class TycoonEngine: ObservableObject {
    @Published var balance: Double = 100
    @Published var tapPower: Double = 10
    @Published var efficiency: Double = 1.0 // 0.2 to 1.0 (click fatigue)
    @Published var offlineEarningsBanner: Double = 0
    @Published var marketEventText: String = "Stable Economy"
    @Published var marketEventMultiplier: Double = 1.0
    @Published var isBankrupt: Bool = false

    @Published var businesses: [Business] = [
        Business(id: "coffee", name: "Coffee Cart", icon: "cup.and.saucer.fill", baseCost: 25, baseIncomePerSec: 3.0, baseUpkeepPerSec: 0.8, costMultiplier: 1.24),
        Business(id: "laundromat", name: "Laundromat", icon: "washer.fill", baseCost: 250, baseIncomePerSec: 22, baseUpkeepPerSec: 6.5, costMultiplier: 1.27),
        Business(id: "dealership", name: "Car Dealership", icon: "car.fill", baseCost: 2_000, baseIncomePerSec: 160, baseUpkeepPerSec: 52, costMultiplier: 1.30),
        Business(id: "bank", name: "Micro Bank", icon: "building.columns.fill", baseCost: 18_000, baseIncomePerSec: 1_250, baseUpkeepPerSec: 420, costMultiplier: 1.33),
        Business(id: "airline", name: "Regional Airline", icon: "airplane", baseCost: 150_000, baseIncomePerSec: 9_800, baseUpkeepPerSec: 3_600, costMultiplier: 1.35),
        Business(id: "holding", name: "Holding Company", icon: "globe.americas.fill", baseCost: 1_200_000, baseIncomePerSec: 75_000, baseUpkeepPerSec: 28_000, costMultiplier: 1.38)
    ]

    @Published var marketAssets: [MarketAsset] = [
        MarketAsset(id: "pine", ticker: "PINE", name: "Pineapple Corp", isCrypto: false, price: 145, volatility: 0.025, priceHistory: [142, 143, 145]),
        MarketAsset(id: "mykr", ticker: "MYKR", name: "Mykrosofft", isCrypto: false, price: 320, volatility: 0.02, priceHistory: [315, 318, 320]),
        MarketAsset(id: "solv", ticker: "SOLV", name: "Solvay Energy", isCrypto: false, price: 78, volatility: 0.035, priceHistory: [76, 77, 78]),
        MarketAsset(id: "btcx", ticker: "BTCX", name: "BitCoinX", isCrypto: true, price: 62_000, volatility: 0.07, priceHistory: [60_500, 61_200, 62_000]),
        MarketAsset(id: "ethx", ticker: "ETHX", name: "EtherX", isCrypto: true, price: 3_100, volatility: 0.085, priceHistory: [2_980, 3_050, 3_100])
    ]

    @Published var luxuryAssets: [LuxuryAsset] = [
        LuxuryAsset(id: "car1", name: "Classic Coupe", category: "Garage", icon: "car.side.fill", cost: 45_000),
        LuxuryAsset(id: "home1", name: "City Penthouse", category: "Real Estate", icon: "building.2.fill", cost: 350_000),
        LuxuryAsset(id: "yacht1", name: "Coastal Yacht", category: "Harbor", icon: "ferry.fill", cost: 1_500_000),
        LuxuryAsset(id: "jet1", name: "Private Jet", category: "Hangar", icon: "airplane.circle.fill", cost: 6_500_000),
        LuxuryAsset(id: "island1", name: "Private Island", category: "Endgame", icon: "sun.horizon.fill", cost: 25_000_000)
    ]

    private let saveKey = "mini_empire_tycoon_v2_save"
    private var lastTick: Date = Date()
    private var marketTickCounter: Int = 0
    private var loopCancellable: AnyCancellable?

    // MARK: - Computed Financials
    var grossIncomePerSec: Double {
        businesses.reduce(0) { $0 + $1.grossIncomePerSec } * marketEventMultiplier
    }

    var totalUpkeepPerSec: Double {
        businesses.reduce(0) { $0 + $1.upkeepPerSec }
    }

    var netIncomePerSec: Double {
        grossIncomePerSec - totalUpkeepPerSec
    }

    var portfolioValue: Double {
        marketAssets.reduce(0) { $0 + $1.positionValue }
    }

    var luxuryValue: Double {
        luxuryAssets.filter(\.owned).reduce(0) { $0 + $1.cost }
    }

    var netWorth: Double {
        balance + portfolioValue + luxuryValue
    }

    var debtInterestPerSec: Double {
        balance < 0 ? abs(balance) * 0.005 : 0
    }

    init() {
        loadState()
        startLoop()
    }

    // MARK: - Player Actions
    func tapToEarn() {
        let earned = tapPower * efficiency
        balance += earned
        // Fatigue decay on rapid tapping
        efficiency = max(0.20, efficiency - 0.06)
        Haptics.light()
        saveState()
    }

    func buyBusiness(id: String) {
        guard let i = businesses.firstIndex(where: { $0.id == id }) else { return }
        let cost = businesses[i].currentCost
        // Allow slight over-leverage up to -10% of net worth to demonstrate debt risk
        guard balance >= cost || (balance - cost) > -(max(500, netWorth * 0.1)) else {
            Haptics.error()
            return
        }
        balance -= cost
        businesses[i].owned += 1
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
        let oldShares = marketAssets[i].sharesOwned
        let oldTotalCost = oldShares * marketAssets[i].averageCost

        marketAssets[i].sharesOwned += sharesBought
        marketAssets[i].averageCost = (oldTotalCost + dollarAmount) / marketAssets[i].sharesOwned
        balance -= dollarAmount
        Haptics.success()
        saveState()
    }

    func sellAllMarketAsset(id: String) {
        guard let i = marketAssets.firstIndex(where: { $0.id == id }),
              marketAssets[i].sharesOwned > 0 else { return }
        balance += marketAssets[i].positionValue
        marketAssets[i].sharesOwned = 0
        marketAssets[i].averageCost = 0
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

                // 1. Cashflow + Debt Interest
                let netFlow = self.netIncomePerSec - self.debtInterestPerSec
                self.balance += netFlow * delta
                self.isBankrupt = self.balance < -5_000

                // 2. Recover Click Efficiency over time
                if self.efficiency < 1.0 {
                    self.efficiency = min(1.0, self.efficiency + 0.08 * delta)
                }

                // 3. Tick Financial Markets every ~2 seconds (8 ticks of 0.25s)
                self.marketTickCounter += 1
                if self.marketTickCounter >= 8 {
                    self.marketTickCounter = 0
                    self.tickMarkets()
                    if Int.random(in: 1...25) == 1 {
                        self.triggerRandomMacroEvent()
                    }
                }
            }
    }

    private func tickMarkets() {
        for i in marketAssets.indices {
            let vol = marketAssets[i].volatility
            let pctChange = Double.random(in: -vol...vol)
            let newPrice = max(1.0, marketAssets[i].price * (1.0 + pctChange))
            marketAssets[i].price = newPrice
            marketAssets[i].priceHistory.append(newPrice)
            if marketAssets[i].priceHistory.count > 20 {
                marketAssets[i].priceHistory.removeFirst()
            }
        }
    }

    private func triggerRandomMacroEvent() {
        let events: [(String, Double)] = [
            ("Bull Run (+35% Rev)", 1.35),
            ("Consumer Boom (+20% Rev)", 1.20),
            ("Stable Economy", 1.0),
            ("Supply Chain Crunch (-20% Rev)", 0.80),
            ("Recession Alert (-35% Rev)", 0.65)
        ]
        if let picked = events.randomElement() {
            marketEventText = picked.0
            marketEventMultiplier = picked.1
        }
    }

    // MARK: - Persistence
    func saveState() {
        let state = SaveState(
            balance: balance,
            tapPower: tapPower,
            efficiency: efficiency,
            businesses: businesses,
            marketAssets: marketAssets,
            luxuryAssets: luxuryAssets,
            lastSavedAt: Date(),
            marketEventText: marketEventText,
            marketEventMultiplier: marketEventMultiplier
        )
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    private func loadState() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let state = try? JSONDecoder().decode(SaveState.self, from: data) else { return }
        balance = state.balance
        tapPower = state.tapPower
        efficiency = state.efficiency
        businesses = state.businesses
        marketAssets = state.marketAssets
        luxuryAssets = state.luxuryAssets
        marketEventText = state.marketEventText
        marketEventMultiplier = state.marketEventMultiplier

        let elapsed = Date().timeIntervalSince(state.lastSavedAt)
        if elapsed > 3 && (netIncomePerSec != 0) {
            let earned = netIncomePerSec * min(elapsed, 86_400) // Cap at 24h
            balance += earned
            offlineEarningsBanner = earned
        }
    }

    func resetGame() {
        UserDefaults.standard.removeObject(forKey: saveKey)
        balance = 100
        tapPower = 10
        efficiency = 1.0
        offlineEarningsBanner = 0
        marketEventText = "Stable Economy"
        marketEventMultiplier = 1.0
        isBankrupt = false
        for i in businesses.indices { businesses[i].owned = 0 }
        for i in marketAssets.indices {
            marketAssets[i].sharesOwned = 0
            marketAssets[i].averageCost = 0
        }
        for i in luxuryAssets.indices { luxuryAssets[i].owned = false }
    }
}