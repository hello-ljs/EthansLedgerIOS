import SwiftUI

struct AssetEditorSheet: View {
    let initialAsset: AssetItem?
    let usdToCnyRate: Double
    let onLookupQuote: (String, AssetType) async -> QuoteResult?
    let onSave: (
        _ existingId: String?,
        _ name: String,
        _ symbol: String,
        _ assetType: AssetType,
        _ currency: Currency,
        _ costPrice: Double,
        _ currentPrice: Double,
        _ quantity: Double
    ) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var symbol: String = ""
    @State private var assetType: AssetType = .stock
    @State private var currency: Currency = .cny
    @State private var costPriceText: String = ""
    @State private var currentPriceText: String = ""
    @State private var quantityText: String = ""

    @State private var isLookingUp: Bool = false
    @State private var lookupStatus: String?
    @State private var validationError: String?

    private var previewCost: Double { Double(costPriceText) ?? 0 }
    private var previewCurrent: Double { Double(currentPriceText) ?? previewCost }
    private var previewQty: Double { Double(quantityText) ?? 0 }
    private var previewFx: Double { currency == .usd ? usdToCnyRate : 1.0 }
    private var previewTotalCny: Double { previewCurrent * previewQty * previewFx }
    private var previewPnlCny: Double { (previewCurrent - previewCost) * previewQty * previewFx }

    var body: some View {
        NavigationStack {
            Form {
                Section("分类与币种") {
                    Picker("资产类型", selection: $assetType) {
                        ForEach(AssetType.allCases) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("计价币种", selection: $currency) {
                        ForEach(Currency.allCases) { cur in
                            Text(cur.displayName).tag(cur)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if assetType != .other {
                    Section("股票 / 基金代码（用于一键刷新价格）") {
                        HStack {
                            TextField(
                                assetType == .fund ? "基金代码 (如 110011)" : "股票代码 (如 600519 / AAPL)",
                                text: $symbol
                            )
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.characters)
                            .onChange(of: symbol) { newVal in
                                let trimmed = newVal.trimmingCharacters(in: .whitespaces)
                                let lower = trimmed.lowercased()
                                let reserved: Set<String> = ["sh", "sz", "bj", "hk", "jj", "us"]
                                if assetType == .stock && trimmed.count >= 2 &&
                                    trimmed.allSatisfy({ $0.isLetter }) &&
                                    !reserved.contains(lower) {
                                    currency = .usd
                                }
                            }

                            Button {
                                Task { await performLookup() }
                            } label: {
                                if isLookingUp {
                                    ProgressView()
                                } else {
                                    Label("查价", systemImage: "magnifyingglass")
                                        .font(.subheadline.weight(.semibold))
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(isLookingUp || symbol.trimmingCharacters(in: .whitespaces).isEmpty)
                        }

                        if let lookupStatus {
                            Text(lookupStatus)
                                .font(.caption)
                                .foregroundColor(LedgerTheme.accentBlue)
                        }
                    }
                }

                Section("资产详情") {
                    TextField("资产名称 *（如 贵州茅台、苹果）", text: $name)

                    HStack {
                        Text("建仓成本 (\(currency.symbol))")
                        Spacer()
                        TextField("必填", text: $costPriceText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }

                    HStack {
                        Text("最新现价 (\(currency.symbol))")
                        Spacer()
                        TextField("留空同成本", text: $currentPriceText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }

                    HStack {
                        Text("持股 / 持有数量")
                        Spacer()
                        TextField("必填", text: $quantityText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }

                if previewQty > 0 && previewCost > 0 {
                    Section("实时试算（折合人民币）") {
                        HStack {
                            Text("资产总额")
                            Spacer()
                            Text("¥\(LedgerFormat.money(previewTotalCny))")
                                .fontWeight(.semibold)
                        }
                        HStack {
                            Text("预计盈亏")
                            Spacer()
                            Text(LedgerFormat.signedMoney(previewPnlCny))
                                .fontWeight(.semibold)
                                .foregroundColor(previewPnlCny >= 0 ? LedgerTheme.profitRed : LedgerTheme.lossGreen)
                        }
                    }
                }

                if let validationError {
                    Section {
                        Text(validationError)
                            .foregroundColor(.red)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle(initialAsset == nil ? "添加资产" : "编辑资产")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { validateAndSave() }
                        .fontWeight(.bold)
                }
            }
            .onAppear {
                if let asset = initialAsset {
                    name = asset.name
                    symbol = asset.symbol
                    assetType = asset.assetType
                    currency = asset.currency
                    costPriceText = LedgerFormat.editable(asset.costPrice)
                    currentPriceText = LedgerFormat.editable(asset.currentPrice)
                    quantityText = LedgerFormat.editable(asset.quantity)
                }
            }
        }
    }

    private func performLookup() async {
        isLookingUp = true
        lookupStatus = nil
        let quote = await onLookupQuote(symbol, assetType)
        isLookingUp = false

        if let quote {
            if name.trimmingCharacters(in: .whitespaces).isEmpty {
                name = quote.name
            }
            let priceStr = LedgerFormat.editable(quote.price)
            currentPriceText = priceStr
            if costPriceText.trimmingCharacters(in: .whitespaces).isEmpty {
                costPriceText = priceStr
            }
            lookupStatus = "已获取：\(quote.name) 最新价 \(priceStr)"
        } else {
            lookupStatus = "未查询到行情，请核对代码或手动输入"
        }
    }

    private func validateAndSave() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let cost = Double(costPriceText.trimmingCharacters(in: .whitespaces))
        let current = Double(currentPriceText.trimmingCharacters(in: .whitespaces)) ?? cost
        let qty = Double(quantityText.trimmingCharacters(in: .whitespaces))

        if trimmedName.isEmpty {
            validationError = "请输入资产名称"
            return
        }
        guard let validCost = cost, validCost >= 0 else {
            validationError = "请输入有效的建仓成本"
            return
        }
        guard let validCurrent = current, validCurrent >= 0 else {
            validationError = "请输入有效的最新现价"
            return
        }
        guard let validQty = qty, validQty > 0 else {
            validationError = "请输入大于 0 的持股数量"
            return
        }

        onSave(initialAsset?.id, trimmedName, symbol, assetType, currency, validCost, validCurrent, validQty)
        dismiss()
    }
}
