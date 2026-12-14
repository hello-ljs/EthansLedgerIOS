import Foundation
import SwiftUI

enum SortOption: String, CaseIterable, Identifiable {
    case valueDesc = "按总额"
    case pnlDesc = "按盈亏额"
    case pnlPctDesc = "按收益率"
    case nameAsc = "按名称"

    var id: String { rawValue }
}

@MainActor
final class PortfolioViewModel: ObservableObject {
    @Published private(set) var summary: PortfolioSummary
    @Published var sortOption: SortOption = .valueDesc {
        didSet { recalculate() }
    }
    @Published private(set) var isRefreshing: Bool = false
    @Published private(set) var lastRefreshText: String?
    @Published var toastMessage: String?

    private let repository: AssetRepository
    private var rawAssets: [AssetItem]
    private var usdToCnyRate: Double

    init(repository: AssetRepository = AssetRepository()) {
        self.repository = repository
        self.rawAssets = repository.loadAssets()
        self.usdToCnyRate = repository.loadUsdToCnyRate()
        self.summary = PortfolioCalculator.calculate(assets: rawAssets, usdToCnyRate: usdToCnyRate)
        recalculate()
    }

    func updateUsdToCnyRate(_ newRate: Double) {
        guard newRate > 0 else { return }
        usdToCnyRate = newRate
        repository.saveUsdToCnyRate(newRate)
        recalculate()
        showToast(String(format: "已更新美元固定汇率：1 USD = %.4f CNY", newRate))
    }

    func saveAsset(
        existingId: String?,
        name: String,
        symbol: String,
        assetType: AssetType,
        currency: Currency,
        costPrice: Double,
        currentPrice: Double,
        quantity: Double
    ) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSymbol = symbol.trimmingCharacters(in: .whitespacesAndNewlines)
        let now = Date()

        if let id = existingId, let idx = rawAssets.firstIndex(where: { $0.id == id }) {
            rawAssets[idx] = AssetItem(
                id: id,
                name: trimmedName,
                symbol: trimmedSymbol,
                assetType: assetType,
                currency: currency,
                costPrice: costPrice,
                currentPrice: currentPrice,
                quantity: quantity,
                lastUpdated: now
            )
            showToast("已更新资产：\(trimmedName)")
        } else {
            rawAssets.append(
                AssetItem(
                    name: trimmedName,
                    symbol: trimmedSymbol,
                    assetType: assetType,
                    currency: currency,
                    costPrice: costPrice,
                    currentPrice: currentPrice,
                    quantity: quantity,
                    lastUpdated: now
                )
            )
            showToast("已添加资产：\(trimmedName)")
        }
        repository.saveAssets(rawAssets)
        recalculate()
    }

    func deleteAsset(id: String) {
        guard let target = rawAssets.first(where: { $0.id == id }) else { return }
        rawAssets.removeAll { $0.id == id }
        repository.saveAssets(rawAssets)
        recalculate()
        showToast("已删除资产：\(target.name)")
    }

    func refreshAllPrices() {
        guard !isRefreshing else { return }
        let eligible = rawAssets.filter {
            $0.assetType != .other && !$0.symbol.trimmingCharacters(in: .whitespaces).isEmpty
        }
        guard !eligible.isEmpty else {
            showToast("暂无填写代码的股票或基金可刷新，请先编辑补充代码")
            return
        }

        isRefreshing = true
        let snapshot = rawAssets

        Task {
            let quotes = await QuoteService.fetchQuotes(for: snapshot)
            let now = Date()
            if !quotes.isEmpty {
                for i in rawAssets.indices {
                    if let q = quotes[rawAssets[i].id] {
                        rawAssets[i].currentPrice = q.price
                        rawAssets[i].lastUpdated = now
                    }
                }
                repository.saveAssets(rawAssets)
                recalculate()

                let formatter = DateFormatter()
                formatter.dateFormat = "HH:mm:ss"
                lastRefreshText = "行情更新于 \(formatter.string(from: now))"
            }

            isRefreshing = false
            if quotes.isEmpty {
                showToast("刷新失败，请检查网络连接或股票/基金代码")
            } else if quotes.count < eligible.count {
                showToast("已刷新 \(quotes.count)/\(eligible.count) 项行情（部分代码未匹配）")
            } else {
                showToast("一键刷新成功，已更新 \(quotes.count) 项最新价格")
            }
        }
    }

    func lookupSingleQuote(rawSymbol: String, assetType: AssetType) async -> QuoteResult? {
        await QuoteService.fetchSingleQuote(rawSymbol: rawSymbol, assetType: assetType)
    }

    private func recalculate() {
        let base = PortfolioCalculator.calculate(assets: rawAssets, usdToCnyRate: usdToCnyRate)
        let sorted: [AssetMetrics]
        switch sortOption {
        case .valueDesc:
            sorted = base.items.sorted { $0.marketValueCny > $1.marketValueCny }
        case .pnlDesc:
            sorted = base.items.sorted { $0.profitLossCny > $1.profitLossCny }
        case .pnlPctDesc:
            sorted = base.items.sorted { $0.profitLossPercent > $1.profitLossPercent }
        case .nameAsc:
            sorted = base.items.sorted { $0.asset.name.localizedCompare($1.asset.name) == .orderedAscending }
        }
        summary = PortfolioSummary(
            usdToCnyRate: base.usdToCnyRate,
            totalAssetsCny: base.totalAssetsCny,
            totalCostCny: base.totalCostCny,
            totalNetProfitLossCny: base.totalNetProfitLossCny,
            totalReturnPercent: base.totalReturnPercent,
            totalProfitCny: base.totalProfitCny,
            totalLossCny: base.totalLossCny,
            items: sorted
        )
    }

    private func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if toastMessage == message {
                toastMessage = nil
            }
        }
    }
}
