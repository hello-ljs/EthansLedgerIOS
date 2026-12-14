import Foundation

final class AssetRepository {
    private let defaults: UserDefaults
    private let assetsKey = "ethans_ledger_assets_v1"
    private let rateKey = "ethans_ledger_usd_rate_v1"
    private let initializedKey = "ethans_ledger_initialized_v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadUsdToCnyRate() -> Double {
        let rate = defaults.double(forKey: rateKey)
        return rate > 0 ? rate : PortfolioCalculator.defaultUsdToCnyRate
    }

    func saveUsdToCnyRate(_ rate: Double) {
        defaults.set(rate, forKey: rateKey)
    }

    func loadAssets() -> [AssetItem] {
        let initialized = defaults.bool(forKey: initializedKey)
        guard let data = defaults.data(forKey: assetsKey) else {
            if !initialized {
                let sample = defaultSampleAssets()
                saveAssets(sample)
                return sample
            }
            return []
        }
        return (try? JSONDecoder().decode([AssetItem].self, from: data)) ?? []
    }

    func saveAssets(_ assets: [AssetItem]) {
        if let data = try? JSONEncoder().encode(assets) {
            defaults.set(data, forKey: assetsKey)
            defaults.set(true, forKey: initializedKey)
        }
    }

    private func defaultSampleAssets() -> [AssetItem] {
        [
            AssetItem(
                name: "贵州茅台",
                symbol: "600519",
                assetType: .stock,
                currency: .cny,
                costPrice: 1480.00,
                currentPrice: 1539.80,
                quantity: 10
            ),
            AssetItem(
                name: "苹果 Apple",
                symbol: "AAPL",
                assetType: .stock,
                currency: .usd,
                costPrice: 210.00,
                currentPrice: 235.50,
                quantity: 20
            ),
            AssetItem(
                name: "易方达优质精选",
                symbol: "110011",
                assetType: .fund,
                currency: .cny,
                costPrice: 4.5000,
                currentPrice: 4.1661,
                quantity: 3000
            ),
            AssetItem(
                name: "平安银行",
                symbol: "000001",
                assetType: .stock,
                currency: .cny,
                costPrice: 12.80,
                currentPrice: 11.96,
                quantity: 1000
            )
        ]
    }
}
