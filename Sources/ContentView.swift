import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var engine: TycoonEngine

    var body: some View {
        TabView {
            HQTabView()
                .tabItem { Label("HQ", systemImage: "chart.bar.fill") }

            BusinessesTabView()
                .tabItem { Label("Empires", systemImage: "building.2.fill") }

            MarketsTabView()
                .tabItem { Label("Markets", systemImage: "chart.line.uptrend.xyaxis") }

            VaultTabView()
                .tabItem { Label("Vault", systemImage: "crown.fill") }
        }
        .onDisappear { engine.saveState() }
    }
}

// MARK: - Tab 1: HQ Dashboard
struct HQTabView: View {
    @EnvironmentObject private var engine: TycoonEngine

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if engine.offlineEarningsBanner != 0 {
                        Button { engine.dismissOfflineBanner() } label: {
                            Text("Offline P&L: \(fmtSigned(engine.offlineEarningsBanner))  ✕")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(engine.offlineEarningsBanner >= 0 ? Color.green.opacity(0.18) : Color.red.opacity(0.18), in: Capsule())
                        }
                    }

                    // Cash & Net Worth Card
                    VStack(spacing: 8) {
                        Text("LIQUID CASH")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                        Text(fmt(engine.balance))
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(engine.balance < 0 ? .red : .primary)

                        Text("Net Worth: \(fmt(engine.netWorth))")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)

                        HStack(spacing: 16) {
                            Text("Gross +\(fmt(engine.grossIncomePerSec))/s")
                                .foregroundStyle(.green)
                            Text("Upkeep -\(fmt(engine.totalUpkeepPerSec))/s")
                                .foregroundStyle(.orange)
                        }
                        .font(.caption.monospacedDigit())

                        Text("Net: \(fmtSigned(engine.netIncomePerSec))/s")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(engine.netIncomePerSec >= 0 ? .green : .red)

                        if engine.isBankrupt {
                            Label("INSOLVENCY WARNING — SELL ASSETS OR TAP!", systemImage: "exclamationmark.triangle.fill")
                                .font(.caption.bold())
                                .foregroundStyle(.red)
                                .padding(.top, 4)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))

                    // Macro Economy Status
                    HStack {
                        Label(engine.marketEventText, systemImage: "waveform.path.ecg")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(Int(engine.marketEventMultiplier * 100))% Rev")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))

                    // Active Tap + Fatigue Meter
                    VStack(spacing: 10) {
                        Button {
                            engine.tapToEarn()
                        } label: {
                            Label("Work / Tap (+\(fmt(engine.tapPower * engine.efficiency)))", systemImage: "hand.tap.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                        }
                        .buttonStyle(.borderedProminent)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Stamina / Efficiency")
                                Spacer()
                                Text("\(Int(engine.efficiency * 100))%")
                            }
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)

                            ProgressView(value: engine.efficiency)
                                .tint(engine.efficiency > 0.5 ? .blue : .orange)
                        }
                    }
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
                .padding()
            }
            .navigationTitle("Mini Empire HQ")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Reset", role: .destructive) { engine.resetGame() }
                }
            }
        }
    }
}

// MARK: - Tab 2: Businesses (with Upkeep)
struct BusinessesTabView: View {
    @EnvironmentObject private var engine: TycoonEngine

    var body: some View {
        NavigationStack {
            List(engine.businesses) { biz in
                HStack(spacing: 12) {
                    Image(systemName: biz.icon)
                        .font(.title2)
                        .frame(width: 34)
                        .foregroundStyle(.blue)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(biz.name) (\(biz.owned))")
                            .font(.headline)
                        Text("+\(fmt(biz.baseIncomePerSec))/s  •  Upkeep -\(fmt(biz.baseUpkeepPerSec))/s")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        engine.buyBusiness(id: biz.id)
                    } label: {
                        Text(fmt(biz.currentCost))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("Empires")
        }
    }
}

// MARK: - Tab 3: Stocks & Crypto Markets
struct MarketsTabView: View {
    @EnvironmentObject private var engine: TycoonEngine

    var body: some View {
        NavigationStack {
            List(engine.marketAssets) { asset in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("\(asset.ticker) • \(asset.name)")
                                .font(.headline)
                            Text(asset.isCrypto ? "Crypto (High Volatility)" : "Equity")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(fmt(asset.price))
                            .font(.headline.monospacedDigit())
                    }

                    if asset.sharesOwned > 0 {
                        HStack {
                            Text("Value: \(fmt(asset.positionValue))")
                            Spacer()
                            Text("P&L: \(fmtSigned(asset.unrealizedPnL))")
                                .foregroundStyle(asset.unrealizedPnL >= 0 ? .green : .red)
                        }
                        .font(.caption.monospacedDigit())
                    }

                    HStack(spacing: 8) {
                        Button("Buy $500") { engine.buyMarketAsset(id: asset.id, dollarAmount: 500) }
                            .buttonStyle(.bordered)
                            .disabled(engine.balance < 500)

                        Button("Buy $5k") { engine.buyMarketAsset(id: asset.id, dollarAmount: 5_000) }
                            .buttonStyle(.bordered)
                            .disabled(engine.balance < 5_000)

                        if asset.sharesOwned > 0 {
                            Button("Sell All", role: .destructive) { engine.sellAllMarketAsset(id: asset.id) }
                                .buttonStyle(.bordered)
                        }
                    }
                    .font(.caption)
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("Markets")
        }
    }
}

// MARK: - Tab 4: Vault & Luxury Assets
struct VaultTabView: View {
    @EnvironmentObject private var engine: TycoonEngine

    var body: some View {
        NavigationStack {
            List(engine.luxuryAssets) { item in
                HStack(spacing: 12) {
                    Image(systemName: item.icon)
                        .font(.title2)
                        .frame(width: 34)
                        .foregroundStyle(item.owned ? .yellow : .secondary)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name)
                            .font(.headline)
                        Text(item.category)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if item.owned {
                        Text("OWNED")
                            .font(.caption.bold())
                            .foregroundStyle(.green)
                    } else {
                        Button(fmt(item.cost)) {
                            engine.buyLuxuryAsset(id: item.id)
                        }
                        .buttonStyle(.bordered)
                        .disabled(engine.balance < item.cost)
                    }
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("Vault & Assets")
        }
    }
}

// MARK: - Formatting Helpers
func fmt(_ value: Double) -> String {
    let f = NumberFormatter()
    f.numberStyle = .currency
    f.currencyCode = "USD"
    f.maximumFractionDigits = abs(value) < 100 ? 1 : 0
    return f.string(from: NSNumber(value: value)) ?? "$0"
}

func fmtSigned(_ value: Double) -> String {
    return value >= 0 ? "+\(fmt(value))" : fmt(value)
}