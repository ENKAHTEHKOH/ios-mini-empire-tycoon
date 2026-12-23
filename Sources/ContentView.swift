import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject private var engine: TycoonEngine

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header Dashboard
                VStack(spacing: 6) {
                    Text(formatCurrency(engine.balance))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("+\(formatCurrency(engine.totalIncomePerSec))/sec")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.green)

                    if engine.offlineEarningsBanner > 0 {
                        Button {
                            engine.dismissOfflineBanner()
                        } label: {
                            Text("Offline earnings: +\(formatCurrency(engine.offlineEarningsBanner))  ✕")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.green.opacity(0.15), in: Capsule())
                        }
                        .padding(.top, 4)
                    }

                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        engine.tapToEarn()
                    } label: {
                        Label("Tap to Earn (+\(formatCurrency(engine.tapPower)))", systemImage: "hand.tap.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 10)
                }
                .padding()
                .background(.ultraThinMaterial)

                // Business Portfolio & Shop
                List {
                    Section("Businesses") {
                        ForEach(engine.businesses) { biz in
                            let canAfford = engine.balance >= biz.currentCost
                            HStack(spacing: 12) {
                                Image(systemName: biz.icon)
                                    .font(.title2)
                                    .frame(width: 34)
                                    .foregroundStyle(canAfford ? .blue : .secondary)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(biz.name) (\(biz.owned))")
                                        .font(.headline)
                                    Text("+\(formatCurrency(biz.baseIncomePerSec))/sec each")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Button {
                                    let generator = UINotificationFeedbackGenerator()
                                    generator.notificationOccurred(.success)
                                    engine.buyBusiness(id: biz.id)
                                } label: {
                                    Text(formatCurrency(biz.currentCost))
                                        .font(.subheadline.weight(.semibold))
                                        .monospacedDigit()
                                }
                                .buttonStyle(.bordered)
                                .disabled(!canAfford)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Mini Empire")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Reset", role: .destructive) {
                        engine.resetGame()
                    }
                }
            }
            .onDisappear {
                engine.saveState()
            }
        }
    }

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = value < 100 ? 1 : 0
        return formatter.string(from: NSNumber(value: value)) ?? "$0"
    }
}