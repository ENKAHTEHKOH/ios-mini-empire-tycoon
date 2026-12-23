import Foundation
import Combine

struct Business: Identifiable, Codable {
    let id: String
    let name: String
    let icon: String
    let baseCost: Double
    let baseIncomePerSec: Double
    let costMultiplier: Double
    var owned: Int = 0

    var currentCost: Double {
        baseCost * pow(costMultiplier, Double(owned))
    }

    var incomePerSec: Double {
        baseIncomePerSec * Double(owned)
    }
}

struct SaveState: Codable {
    var balance: Double
    var tapPower: Double
    var businesses: [Business]
    var lastSavedAt: Date
}

@MainActor
final class TycoonEngine: ObservableObject {
    @Published var balance: Double = 0
    @Published var tapPower: Double = 5
    @Published var offlineEarningsBanner: Double = 0
    @Published var businesses: [Business] = [
        Business(id: "coffee", name: "Coffee Cart", icon: "cup.and.saucer.fill", baseCost: 25, baseIncomePerSec: 1.5, costMultiplier: 1.22),
        Business(id: "laundromat", name: "Laundromat", icon: "washer.fill", baseCost: 200, baseIncomePerSec: 12, costMultiplier: 1.25),
        Business(id: "dealership", name: "Car Dealership", icon: "car.fill", baseCost: 1_500, baseIncomePerSec: 85, costMultiplier: 1.28),
        Business(id: "bank", name: "Micro Bank", icon: "building.columns.fill", baseCost: 12_000, baseIncomePerSec: 640, costMultiplier: 1.30),
        Business(id: "airline", name: "Regional Airline", icon: "airplane", baseCost: 100_000, baseIncomePerSec: 5_200, costMultiplier: 1.32)
    ]

    private let saveKey = "mini_empire_tycoon_save_v1"
    private var lastTick: Date = Date()
    private var timer: AnyCancellable?

    var totalIncomePerSec: Double {
        businesses.reduce(0) { $0 + $1.incomePerSec }
    }

    init() {
        loadState()
        startLoop()
    }

    func tapToEarn() {
        balance += tapPower
        saveState()
    }

    func buyBusiness(id: String) {
        guard let index = businesses.firstIndex(where: { $0.id == id }) else { return }
        let cost = businesses[index].currentCost
        guard balance >= cost else { return }

        balance -= cost
        businesses[index].owned += 1
        saveState()
    }

    func dismissOfflineBanner() {
        offlineEarningsBanner = 0
    }

    private func startLoop() {
        lastTick = Date()
        timer = Timer.publish(every: 0.25, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in
                guard let self else { return }
                let delta = now.timeIntervalSince(self.lastTick)
                self.lastTick = now
                if delta > 0 {
                    self.balance += self.totalIncomePerSec * delta
                }
            }
    }

    func saveState() {
        let state = SaveState(
            balance: balance,
            tapPower: tapPower,
            businesses: businesses,
            lastSavedAt: Date()
        )
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    private func loadState() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let state = try? JSONDecoder().decode(SaveState.self, from: data) else {
            return
        }
        balance = state.balance
        tapPower = state.tapPower
        businesses = state.businesses

        let elapsed = Date().timeIntervalSince(state.lastSavedAt)
        if elapsed > 2 && totalIncomePerSec > 0 {
            let earned = totalIncomePerSec * elapsed
            balance += earned
            offlineEarningsBanner = earned
        }
    }

    func resetGame() {
        UserDefaults.standard.removeObject(forKey: saveKey)
        balance = 0
        tapPower = 5
        offlineEarningsBanner = 0
        for i in businesses.indices {
            businesses[i].owned = 0
        }
    }
}