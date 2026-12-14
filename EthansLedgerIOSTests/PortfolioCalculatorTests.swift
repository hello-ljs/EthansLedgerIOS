import XCTest
@testable import EthansLedger

final class PortfolioCalculatorTests: XCTestCase {

    func testMixedCnyAndUsdPortfolioRatios() {
        let fx = 7.0
        let assets = [
            AssetItem(id: "a1", name: "A股盈利", symbol: "600519", assetType: .stock, currency: .cny, costPrice: 100, currentPrice: 150, quantity: 10),
            AssetItem(id: "a2", name: "美股盈利", symbol: "AAPL", assetType: .stock, currency: .usd, costPrice: 10, currentPrice: 20, quantity: 10),
            AssetItem(id: "a3", name: "基金亏损", symbol: "110011", assetType: .fund, currency: .cny, costPrice: 1.0, currentPrice: 0.7, quantity: 1000),
            AssetItem(id: "a4", name: "美股亏损", symbol: "TSLA", assetType: .stock, currency: .usd, costPrice: 10, currentPrice: 4, quantity: 10)
        ]

        let summary = PortfolioCalculator.calculate(assets: assets, usdToCnyRate: fx)

        XCTAssertEqual(summary.totalAssetsCny, 3880.0, accuracy: 1e-6)
        XCTAssertEqual(summary.totalCostCny, 3400.0, accuracy: 1e-6)
        XCTAssertEqual(summary.totalProfitCny, 1200.0, accuracy: 1e-6)
        XCTAssertEqual(summary.totalLossCny, 720.0, accuracy: 1e-6)
        XCTAssertEqual(summary.totalNetProfitLossCny, 480.0, accuracy: 1e-6)

        let m1 = summary.items.first { $0.asset.id == "a1" }!
        let m2 = summary.items.first { $0.asset.id == "a2" }!
        let m3 = summary.items.first { $0.asset.id == "a3" }!
        let m4 = summary.items.first { $0.asset.id == "a4" }!

        XCTAssertEqual(m1.profitSharePercent, 500.0 / 1200.0 * 100.0, accuracy: 1e-6)
        XCTAssertEqual(m2.profitSharePercent, 700.0 / 1200.0 * 100.0, accuracy: 1e-6)
        XCTAssertEqual(m3.lossSharePercent, 300.0 / 720.0 * 100.0, accuracy: 1e-6)
        XCTAssertEqual(m4.lossSharePercent, 420.0 / 720.0 * 100.0, accuracy: 1e-6)

        let totalAssetShare = summary.items.reduce(0.0) { $0 + $1.assetSharePercent }
        XCTAssertEqual(totalAssetShare, 100.0, accuracy: 1e-6)
    }

    func testQuoteNormalizationAndParsing() {
        XCTAssertEqual(QuoteService.normalizeSymbol("600519", assetType: .stock), "sh600519")
        XCTAssertEqual(QuoteService.normalizeSymbol("000001", assetType: .stock), "sz000001")
        XCTAssertEqual(QuoteService.normalizeSymbol("00700", assetType: .stock), "hk00700")
        XCTAssertEqual(QuoteService.normalizeSymbol("aapl", assetType: .stock), "usAAPL")
        XCTAssertEqual(QuoteService.normalizeSymbol("110011", assetType: .fund), "jj110011")

        let sample = """
        v_sh600519="1~贵州茅台~600519~1539.80~1542.00~1535.00";
        v_usAAPL="200~苹果~AAPL.OQ~339.17~338.65~339.73";
        v_jj110011="110011~易方达优质精选混合(QDII)A~0.0000~0.0000~~4.1661~5.9561~0.4194~2026-12-14~";
        """
        let parsed = QuoteService.parseTencentResponse(sample)
        XCTAssertEqual(parsed["sh600519"]?.price ?? 0, 1539.80, accuracy: 1e-6)
        XCTAssertEqual(parsed["usAAPL"]?.price ?? 0, 339.17, accuracy: 1e-6)
        XCTAssertEqual(parsed["jj110011"]?.price ?? 0, 4.1661, accuracy: 1e-6)
    }
}
