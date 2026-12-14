import Foundation

enum Currency: String, Codable, CaseIterable, Identifiable {
    case cny = "CNY"
    case usd = "USD"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .cny: return "¥"
        case .usd: return "$"
        }
    }

    var displayName: String {
        switch self {
        case .cny: return "人民币 (CNY)"
        case .usd: return "美元 (USD)"
        }
    }
}

enum AssetType: String, Codable, CaseIterable, Identifiable {
    case stock = "STOCK"
    case fund = "FUND"
    case other = "OTHER"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .stock: return "股票 / ETF"
        case .fund: return "场外基金"
        case .other: return "其他资产"
        }
    }
}

struct AssetItem: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var symbol: String
    var assetType: AssetType
    var currency: Currency
    var costPrice: Double
    var currentPrice: Double
    var quantity: Double
    var lastUpdated: Date

    init(
        id: String = UUID().uuidString,
        name: String,
        symbol: String = "",
        assetType: AssetType = .stock,
        currency: Currency = .cny,
        costPrice: Double,
        currentPrice: Double,
        quantity: Double,
        lastUpdated: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.assetType = assetType
        self.currency = currency
        self.costPrice = costPrice
        self.currentPrice = currentPrice
        self.quantity = quantity
        self.lastUpdated = lastUpdated
    }
}

struct AssetMetrics: Identifiable, Equatable {
    var id: String { asset.id }

    let asset: AssetItem
    let appliedFxRate: Double
    let costTotalOriginal: Double
    let marketValueOriginal: Double
    let profitLossOriginal: Double
    let costTotalCny: Double
    let marketValueCny: Double
    let profitLossCny: Double
    let profitLossPercent: Double
    let assetSharePercent: Double
    let profitSharePercent: Double
    let lossSharePercent: Double

    var isProfit: Bool { profitLossCny > 1e-6 }
    var isLoss: Bool { profitLossCny < -1e-6 }
}

struct PortfolioSummary: Equatable {
    let usdToCnyRate: Double
    let totalAssetsCny: Double
    let totalCostCny: Double
    let totalNetProfitLossCny: Double
    let totalReturnPercent: Double
    let totalProfitCny: Double
    let totalLossCny: Double
    let items: [AssetMetrics]
}
