import SwiftUI
import Charts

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

// MARK: - Tab 1: Executive HQ Dashboard
struct HQTabView: View {
    @EnvironmentObject private var engine: TycoonEngine

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // Live News Ticker
                    if let latest = engine.newsFeed.first {
                        HStack(spacing: 8) {
                            Image(systemName: "dot.radiowaves.left.and.right")
                                .foregroundStyle(.red)
                            Text(latest.headline)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
                    }

                    if engine.offlineEarningsBanner != 0 {
                        Button { engine.dismissOfflineBanner() } label: {
                            Text("Offline P&L: \(fmtSigned(engine.offlineEarningsBanner))  ✕")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(engine.offlineEarningsBanner >= 0 ? Color.green.opacity(0.18) : Color.red.opacity(0.18), in: Capsule())
                        }
                    }

                    // Liquid Cash & Net Worth Card
                    VStack(spacing: 6) {
                        Text("NET WORTH")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                        Text(fmt(engine.netWorth))
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(engine.netWorth < 0 ? .red : .primary)

                        HStack(spacing: 16) {
                            Text("Cash: \(fmt(engine.balance))")
                            Text("Debt: \(fmt(engine.loanPrincipal))")
                                .foregroundStyle(engine.loanPrincipal > 0 ? .orange : .secondary)
                        }
                        .font(.caption.monospacedDigit())

                        HStack(spacing: 12) {
                            Text("+\(fmt(engine.grossIncomePerSec))/s").foregroundStyle(.green)
                            Text("-\(fmt(engine.totalUpkeepPerSec + engine.loanInterestPerSec))/s").foregroundStyle(.orange)
                            Text("D/E: \(String(format: "%.2f", engine.debtToEquityRatio))x").foregroundStyle(.secondary)
                        }
                        .font(.caption2.monospacedDigit())

                        if engine.isBankrupt {
                            Label("INSOLVENCY ALERT", systemImage: "exclamationmark.triangle.fill")
                                .font(.caption.bold())
                                .foregroundStyle(.red)
                                .padding(.top, 2)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))

                    // Asset Allocation Telemetry (SwiftUI Charts)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ASSET ALLOCATION")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)

                        let data: [(String, Double, Color)] = [
                            ("Cash", max(0, engine.balance), .green),
                            ("Markets", engine.portfolioValue, .blue),
                            ("Vault", engine.luxuryValue, .yellow)
                        ].filter { $0.1 > 0 }

                        if data.isEmpty {
                            Text("No assets allocated yet.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Chart(data, id: \.0) { item in
                                SectorMark(
                                    angle: .value("Value", item.1),
                                    innerRadius: .ratio(0.6),
                                    angularInset: 1.5
                                )
                                .foregroundStyle(item.2)
                                .cornerRadius(4)
                            }
                            .frame(height: 150)

                            HStack(spacing: 16) {
                                ForEach(data, id: \.0) { item in
                                    HStack(spacing: 4) {
                                        Circle().fill(item.2).frame(width: 8, height: 8)
                                        Text("\(item.0): \(fmt(item.1))")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))

                    // Macro Economy Cycle FSM Card
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("MACRO CYCLE: \(engine.macroPhase.rawValue.uppercased())")
                                .font(.caption.bold())
                                .foregroundStyle(macroColor(engine.macroPhase))
                            Text(engine.macroPhase.summary)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(Int(engine.macroPhase.baseLoanRateAPR * 100))% APR")
                            .font(.caption.bold().monospacedDigit())
                    }
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))

                    // Active Tap + Fatigue Meter
                    VStack(spacing: 8) {
                        Button {
                            engine.tapToEarn()
                        } label: {
                            Label("Execute Work (+\(fmt(engine.tapPower * engine.efficiency)))", systemImage: "hand.tap.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)

                        HStack {
                            Text("Efficiency")
                            Spacer()
                            Text("\(Int(engine.efficiency * 100))%")
                        }
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        ProgressView(value: engine.efficiency)
                            .tint(engine.efficiency > 0.5 ? .blue : .orange)
                    }
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))

                    // Credit Line / Bank Loans
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("Corporate Credit Line", systemImage: "banknote.fill")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("Avail: \(fmt(engine.availableCredit))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        HStack(spacing: 8) {
                            Button("Borrow $1k") { engine.drawLoan(amount: 1_000) }
                                .buttonStyle(.bordered)
                                .disabled(engine.availableCredit < 1_000)
                            Button("Borrow $10k") { engine.drawLoan(amount: 10_000) }
                                .buttonStyle(.bordered)
                                .disabled(engine.availableCredit < 10_000)
                            if engine.loanPrincipal > 0 {
                                Button("Repay $1k") { engine.repayLoan(amount: 1_000) }
                                    .buttonStyle(.bordered)
                                    .tint(.green)
                            }
                        }
                        .font(.caption)
                    }
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))

                    // Quarterly P&L Ledger
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Q\(engine.ledger.quarterNumber) LIVE P&L STATEMENT")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                        LabeledContent("Gross Revenue", value: fmt(engine.ledger.quarterlyRevenue))
                        LabeledContent("Operating Upkeep", value: "-\(fmt(engine.ledger.quarterlyUpkeep))")
                        LabeledContent("Debt Interest", value: "-\(fmt(engine.ledger.quarterlyInterest))")
                        LabeledContent("Est. Tax (21%)", value: "-\(fmt(engine.ledger.estimatedTaxDue))")
                        Divider()
                        LabeledContent("Net Profit", value: fmtSigned(engine.ledger.netIncome))
                            .font(.subheadline.bold())
                            .foregroundStyle(engine.ledger.netIncome >= 0 ? .green : .red)
                    }
                    .font(.caption.monospacedDigit())
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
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

    private func macroColor(_ phase: MacroPhase) -> Color {
        switch phase {
        case .boom: return .green
        case .stagnation: return .blue
        case .recession: return .orange
        case .hyperinflation: return .red
        }
    }
}

// MARK: - Tab 2: Businesses
struct BusinessesTabView: View {
    @EnvironmentObject private var engine: TycoonEngine

    var body: some View {
        NavigationStack {
            List {
                Section("C-Suite Executives") {
                    ForEach(engine.executives) { exec in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(exec.role) • \(exec.name)")
                                    .font(.headline)
                                Text("\(exec.effectSummary) • Salary -\(fmt(exec.salaryPerSec))/s")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if exec.hired {
                                Text("HIRED").font(.caption.bold()).foregroundStyle(.green)
                            } else {
                                Button(fmt(exec.hireCost)) { engine.hireExecutive(id: exec.id) }
                                    .buttonStyle(.bordered)
                                    .font(.caption.bold())
                                    .disabled(engine.balance < exec.hireCost)
                            }
                        }
                    }
                }

                Section("8 Core Verticals & Supply Chain") {
                    ForEach(engine.businesses) { biz in
                        let integrated = engine.isIntegrated(biz.vertical)
                        HStack(spacing: 12) {
                            Image(systemName: biz.icon)
                                .font(.title2)
                                .frame(width: 32)
                                .foregroundStyle(.blue)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(biz.name) (\(biz.owned))")
                                    .font(.headline)
                                Text("\(biz.vertical.rawValue) • +\(fmt(biz.baseIncomePerSec))/s")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if let dep = biz.vertical.upstreamDependency {
                                    Text(integrated ? "✓ Integrated w/ \(dep.rawValue)" : "⚠ Needs \(dep.rawValue) (+35% upkeep)")
                                        .font(.caption2)
                                        .foregroundStyle(integrated ? .green : .orange)
                                }
                            }

                            Spacer()

                            Button(fmt(biz.currentCost)) { engine.buyBusiness(id: biz.id) }
                                .buttonStyle(.bordered)
                                .font(.caption.weight(.semibold))
                                .monospacedDigit()
                                .disabled(engine.balance < biz.currentCost)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Empires & C-Suite")
        }
    }
}

// MARK: - Tab 3: Markets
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
                            Text(asset.isCrypto ? "Crypto (High Vol)" : "Equity")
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

// MARK: - Tab 4: Vault
struct VaultTabView: View {
    @EnvironmentObject private var engine: TycoonEngine

    var body: some View {
        NavigationStack {
            List {
                Section("Corporate Standing") {
                    LabeledContent("Valuation Tier", value: engine.valuationTier.rawValue)
                        .font(.headline)
                    LabeledContent("Credit Multiplier", value: "\(engine.valuationTier.creditMultiplier)x Assets")
                    LabeledContent("Total Net Worth", value: fmt(engine.netWorth))
                }

                Section("AI Rival Corporations") {
                    ForEach(engine.rivals) { rival in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(rival.name).font(.headline)
                                Spacer()
                                Text(fmt(rival.valuation))
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(rival.valuation > engine.netWorth ? .red : .green)
                            }
                            Text("\(rival.sector) • \(rival.lastAction)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("Luxury Vault & Collectibles") {
                    ForEach(engine.luxuryAssets) { item in
                        HStack(spacing: 12) {
                            Image(systemName: item.icon)
                                .font(.title2)
                                .frame(width: 34)
                                .foregroundStyle(item.owned ? .yellow : .secondary)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.headline)
                                Text(item.category).font(.caption).foregroundStyle(.secondary)
                            }

                            Spacer()

                            if item.owned {
                                Text("OWNED").font(.caption.bold()).foregroundStyle(.green)
                            } else {
                                Button(fmt(item.cost)) { engine.buyLuxuryAsset(id: item.id) }
                                    .buttonStyle(.bordered)
                                    .disabled(engine.balance < item.cost)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Standing & Vault")
        }
    }
}

// MARK: - Formatting
func fmt(_ value: Double) -> String {
    let f = NumberFormatter()
    f.numberStyle = .currency
    f.currencyCode = "USD"
    f.maximumFractionDigits = abs(value) < 100 ? 1 : 0
    return f.string(from: NSNumber(value: value)) ?? "$0"
}

func fmtSigned(_ value: Double) -> String {
    value >= 0 ? "+\(fmt(value))" : fmt(value)
}