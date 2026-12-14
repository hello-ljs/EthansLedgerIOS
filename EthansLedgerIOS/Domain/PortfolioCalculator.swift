import Foundation

/// Pure calculation engine for Ethan's记账本 (iOS).
/// Normalizes CNY and USD holdings into CNY using the fixed USD/CNY rate.
enum PortfolioCalculator {
    static let defaultUsdToCnyRate: Double = 7.25
    private static let epsilon: Double = 1e-9

    static func calculate(assets: [AssetItem], usdToCnyRate: Double) -> PortfolioSummary {
        let safeRate = usdToCnyRate > 0 ? usdToCnyRate : defaultUsdToCnyRate

        struct RawEntry {
            let asset: AssetItem
            let fxRate: Double
            let costOrig: Double
            let valOrig: Double
            let pnlOrig: Double
            let costCny: Double
            let valCny: Double
            let pnlCny: Double
            let pnlPct: Double
        }

        let rawList: [RawEntry] = assets.map { asset in
            let fx = (asset.currency == .usd) ? safeRate : 1.0
            let qty = max(0.0, asset.quantity)
            let cost = max(0.0, asset.costPrice)
            let current = max(0.0, asset.currentPrice)

            let costOrig = cost * qty
            let valOrig = current * qty
            let pnlOrig = valOrig - costOrig

            let costCny = costOrig * fx
            let valCny = valOrig * fx
            let pnlCny = pnlOrig * fx
            let pnlPct = costOrig > epsilon ? (pnlOrig / costOrig) * 100.0 : 0.0

            return RawEntry(
                asset: asset,
                fxRate: fx,
                costOrig: costOrig,
                valOrig: valOrig,
                pnlOrig: pnlOrig,
                costCny: costCny,
                valCny: valCny,
                pnlCny: pnlCny,
                pnlPct: pnlPct
            )
        }

        let totalAssetsCny = rawList.reduce(0.0) { $0 + $1.valCny }
        let totalCostCny = rawList.reduce(0.0) { $0 + $1.costCny }
        let totalNetPnlCny = totalAssetsCny - totalCostCny
        let totalReturnPct = totalCostCny > epsilon ? (totalNetPnlCny / totalCostCny) * 100.0 : 0.0

        let totalProfitCny = rawList.filter { $0.pnlCny > epsilon }.reduce(0.0) { $0 + $1.pnlCny }
        let totalLossCny = rawList.filter { $0.pnlCny < -epsilon }.reduce(0.0) { $0 + abs($1.pnlCny) }

        let metrics: [AssetMetrics] = rawList.map { r in
            let assetShare = totalAssetsCny > epsilon ? (r.valCny / totalAssetsCny) * 100.0 : 0.0
            let profitShare: Double = (r.pnlCny > epsilon && totalProfitCny > epsilon)
                ? (r.pnlCny / totalProfitCny) * 100.0 : 0.0
            let lossShare: Double = (r.pnlCny < -epsilon && totalLossCny > epsilon)
                ? (abs(r.pnlCny) / totalLossCny) * 100.0 : 0.0

            return AssetMetrics(
                asset: r.asset,
                appliedFxRate: r.fxRate,
                costTotalOriginal: r.costOrig,
                marketValueOriginal: r.valOrig,
                profitLossOriginal: r.pnlOrig,
                costTotalCny: r.costCny,
                marketValueCny: r.valCny,
                profitLossCny: r.pnlCny,
                profitLossPercent: r.pnlPct,
                assetSharePercent: assetShare,
                profitSharePercent: profitShare,
                lossSharePercent: lossShare
            )
        }

        return PortfolioSummary(
            usdToCnyRate: safeRate,
            totalAssetsCny: totalAssetsCny,
            totalCostCny: totalCostCny,
            totalNetProfitLossCny: totalNetPnlCny,
            totalReturnPercent: totalReturnPct,
            totalProfitCny: totalProfitCny,
            totalLossCny: totalLossCny,
            items: metrics
        )
    }
}
