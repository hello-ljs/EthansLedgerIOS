import SwiftUI

struct LedgerView: View {
    @ObservedObject var viewModel: PortfolioViewModel

    @State private var showAddSheet = false
    @State private var editingAsset: AssetItem?
    @State private var showRateSheet = false
    @State private var deletingAsset: AssetItem?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                LedgerTheme.pageBg.ignoresSafeArea()

                ScrollView {
                    LazyVStack(spacing: 14) {
                        PortfolioOverviewCard(
                            summary: viewModel.summary,
                            lastRefreshText: viewModel.lastRefreshText,
                            onTapRate: { showRateSheet = true }
                        )

                        // Header + Sort selector
                        HStack {
                            Text("持仓明细 (\(viewModel.summary.items.count))")
                                .font(.headline.weight(.bold))
                                .foregroundColor(LedgerTheme.textPrimary)
                            Spacer()
                            Menu {
                                ForEach(SortOption.allCases) { opt in
                                    Button {
                                        viewModel.sortOption = opt
                                    } label: {
                                        if viewModel.sortOption == opt {
                                            Label(opt.rawValue, systemImage: "checkmark")
                                        } else {
                                            Text(opt.rawValue)
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(viewModel.sortOption.rawValue)
                                        .font(.caption.weight(.semibold))
                                    Image(systemName: "arrow.up.arrow.down")
                                        .font(.caption2)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.white)
                                .foregroundColor(LedgerTheme.textPrimary)
                                .cornerRadius(14)
                            }
                        }
                        .padding(.top, 2)

                        if viewModel.summary.items.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "chart.pie")
                                    .font(.largeTitle)
                                    .foregroundColor(LedgerTheme.textSecondary)
                                Text("还没有添加资产")
                                    .font(.headline)
                                    .foregroundColor(LedgerTheme.textPrimary)
                                Text("点击右上角「+」开始记录您的股票、基金或美元资产")
                                    .font(.caption)
                                    .foregroundColor(LedgerTheme.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 36)
                            .background(Color.white)
                            .cornerRadius(16)
                        } else {
                            ForEach(viewModel.summary.items) { metrics in
                                AssetHoldingCard(
                                    metrics: metrics,
                                    onEdit: { editingAsset = metrics.asset },
                                    onDelete: { deletingAsset = metrics.asset }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 80)
                }

                if let toast = viewModel.toastMessage {
                    Text(toast)
                        .font(.footnote.weight(.medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(LedgerTheme.navyDark.opacity(0.92))
                        .cornerRadius(20)
                        .padding(.bottom, 20)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: viewModel.toastMessage)
            .navigationTitle("Ethan's记账本")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showRateSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "dollarsign.circle.fill")
                                .foregroundColor(.orange)
                            Text(String(format: "%.2f", viewModel.summary.usdToCnyRate))
                                .font(.caption.weight(.semibold))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(LedgerTheme.usdAmberBg)
                        .foregroundColor(LedgerTheme.usdAmber)
                        .cornerRadius(12)
                    }
                }

                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        viewModel.refreshAllPrices()
                    } label: {
                        if viewModel.isRefreshing {
                            ProgressView()
                        } else {
                            Label("一键刷新", systemImage: "arrow.clockwise")
                        }
                    }
                    .disabled(viewModel.isRefreshing)

                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AssetEditorSheet(
                    initialAsset: nil,
                    usdToCnyRate: viewModel.summary.usdToCnyRate,
                    onLookupQuote: { symbol, type in
                        await viewModel.lookupSingleQuote(rawSymbol: symbol, assetType: type)
                    },
                    onSave: { id, name, symbol, type, cur, cost, current, qty in
                        viewModel.saveAsset(
                            existingId: id,
                            name: name,
                            symbol: symbol,
                            assetType: type,
                            currency: cur,
                            costPrice: cost,
                            currentPrice: current,
                            quantity: qty
                        )
                    }
                )
            }
            .sheet(item: $editingAsset) { asset in
                AssetEditorSheet(
                    initialAsset: asset,
                    usdToCnyRate: viewModel.summary.usdToCnyRate,
                    onLookupQuote: { symbol, type in
                        await viewModel.lookupSingleQuote(rawSymbol: symbol, assetType: type)
                    },
                    onSave: { id, name, symbol, type, cur, cost, current, qty in
                        viewModel.saveAsset(
                            existingId: id,
                            name: name,
                            symbol: symbol,
                            assetType: type,
                            currency: cur,
                            costPrice: cost,
                            currentPrice: current,
                            quantity: qty
                        )
                    }
                )
            }
            .sheet(isPresented: $showRateSheet) {
                ExchangeRateSheet(currentRate: viewModel.summary.usdToCnyRate) { newRate in
                    viewModel.updateUsdToCnyRate(newRate)
                }
            }
            .alert(
                "确认删除",
                isPresented: Binding(
                    get: { deletingAsset != nil },
                    set: { if !$0 { deletingAsset = nil } }
                ),
                presenting: deletingAsset
            ) { asset in
                Button("删除", role: .destructive) {
                    viewModel.deleteAsset(id: asset.id)
                    deletingAsset = nil
                }
                Button("取消", role: .cancel) {
                    deletingAsset = nil
                }
            } message: { asset in
                Text("确定要删除「\(asset.name)」吗？此操作无法撤销。")
            }
        }
    }
}

private struct PortfolioOverviewCard: View {
    let summary: PortfolioSummary
    let lastRefreshText: String?
    let onTapRate: () -> Void

    private var netColor: Color {
        if summary.totalNetProfitLossCny > 1e-6 { return Color(red: 248/255, green: 113/255, blue: 113/255) }
        if summary.totalNetProfitLossCny < -1e-6 { return Color(red: 52/255, green: 211/255, blue: 153/255) }
        return Color.gray
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("总资产折合 (CNY)")
                    .font(.caption)
                    .foregroundColor(Color(white: 0.72))
                Spacer()
                Button(action: onTapRate) {
                    Text(String(format: "美元汇率 %.2f ›", summary.usdToCnyRate))
                        .font(.caption.weight(.medium))
                        .foregroundColor(Color(red: 251/255, green: 191/255, blue: 36/255))
                }
            }

            Text("¥\(LedgerFormat.money(summary.totalAssetsCny))")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("总建仓成本")
                        .font(.caption2)
                        .foregroundColor(Color(white: 0.68))
                    Text("¥\(LedgerFormat.money(summary.totalCostCny))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white.opacity(0.9))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("累计净盈亏 / 收益率")
                        .font(.caption2)
                        .foregroundColor(Color(white: 0.68))
                    Text("\(LedgerFormat.signedMoney(summary.totalNetProfitLossCny)) (\(LedgerFormat.signedPercent(summary.totalReturnPercent)))")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(netColor)
                }
            }

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("总盈利额")
                        .font(.caption2)
                        .foregroundColor(Color(red: 252/255, green: 165/255, blue: 165/255))
                    Text("+¥\(LedgerFormat.money(summary.totalProfitCny))")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(Color(red: 248/255, green: 113/255, blue: 113/255))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.red.opacity(0.16))
                .cornerRadius(12)

                VStack(alignment: .leading, spacing: 2) {
                    Text("总亏损额")
                        .font(.caption2)
                        .foregroundColor(Color(red: 110/255, green: 231/255, blue: 183/255))
                    Text("-¥\(LedgerFormat.money(summary.totalLossCny))")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(Color(red: 52/255, green: 211/255, blue: 153/255))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.green.opacity(0.16))
                .cornerRadius(12)
            }

            if !summary.items.isEmpty && summary.totalAssetsCny > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("资产占比分布")
                            .font(.caption2)
                            .foregroundColor(Color(white: 0.68))
                        Spacer()
                        if let lastRefreshText {
                            Text(lastRefreshText)
                                .font(.caption2)
                                .foregroundColor(Color(white: 0.6))
                        }
                    }

                    GeometryReader { geo in
                        HStack(spacing: 1) {
                            ForEach(Array(summary.items.enumerated()), id: \.element.id) { idx, item in
                                let width = max(0, geo.size.width * CGFloat(item.assetSharePercent / 100.0))
                                if width > 1 {
                                    Rectangle()
                                        .fill(LedgerTheme.allocationPalette[idx % LedgerTheme.allocationPalette.count])
                                        .frame(width: width)
                                }
                            }
                        }
                    }
                    .frame(height: 8)
                    .background(Color.white.opacity(0.12))
                    .cornerRadius(4)
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [LedgerTheme.navyDark, LedgerTheme.navyCard],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.12), radius: 8, y: 4)
    }
}

private struct AssetHoldingCard: View {
    let metrics: AssetMetrics
    let onEdit: () -> Void
    let onDelete: () -> Void

    private var pnlColor: Color {
        if metrics.isProfit { return LedgerTheme.profitRed }
        if metrics.isLoss { return LedgerTheme.lossGreen }
        return LedgerTheme.textSecondary
    }

    private var pnlBg: Color {
        if metrics.isProfit { return LedgerTheme.profitRedBg }
        if metrics.isLoss { return LedgerTheme.lossGreenBg }
        return Color(white: 0.94)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(metrics.asset.name)
                            .font(.headline.weight(.bold))
                            .foregroundColor(LedgerTheme.textPrimary)
                            .lineLimit(1)

                        if !metrics.asset.symbol.isEmpty {
                            Text(metrics.asset.symbol.uppercased())
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(LedgerTheme.accentBlueBg)
                                .foregroundColor(LedgerTheme.accentBlue)
                                .cornerRadius(6)
                        }

                        if metrics.asset.currency == .usd {
                            Text("USD")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(LedgerTheme.usdAmberBg)
                                .foregroundColor(LedgerTheme.usdAmber)
                                .cornerRadius(6)
                        }
                    }

                    Text(
                        metrics.asset.currency == .usd
                            ? "\(metrics.asset.assetType.displayName) · 汇率 \(String(format: "%.2f", metrics.appliedFxRate))"
                            : metrics.asset.assetType.displayName
                    )
                    .font(.caption2)
                    .foregroundColor(LedgerTheme.textSecondary)
                }

                Spacer()

                HStack(spacing: 12) {
                    Button(action: onEdit) {
                        Image(systemName: "pencil")
                            .foregroundColor(LedgerTheme.textSecondary)
                    }
                    Button(action: onDelete) {
                        Image(systemName: "trash")
                            .foregroundColor(LedgerTheme.textSecondary)
                    }
                }
                .buttonStyle(.plain)
            }

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("资产总额 (CNY)")
                        .font(.caption2)
                        .foregroundColor(LedgerTheme.textSecondary)
                    Text("¥\(LedgerFormat.money(metrics.marketValueCny))")
                        .font(.title3.weight(.bold))
                        .foregroundColor(LedgerTheme.textPrimary)
                    if metrics.asset.currency == .usd {
                        Text("原币种 $\(LedgerFormat.money(metrics.marketValueOriginal))")
                            .font(.caption2)
                            .foregroundColor(LedgerTheme.usdAmber)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 3) {
                    Text("盈亏 / 盈亏比")
                        .font(.caption2)
                        .foregroundColor(LedgerTheme.textSecondary)
                    Text(LedgerFormat.signedMoney(metrics.profitLossCny))
                        .font(.headline.weight(.bold))
                        .foregroundColor(pnlColor)
                    Text(LedgerFormat.signedPercent(metrics.profitLossPercent))
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(pnlBg)
                        .foregroundColor(pnlColor)
                        .cornerRadius(6)
                }
            }

            Divider()

            HStack {
                miniInfo("建仓成本", "\(metrics.asset.currency.symbol)\(LedgerFormat.price(metrics.asset.costPrice))")
                Spacer()
                miniInfo("最新现价", "\(metrics.asset.currency.symbol)\(LedgerFormat.price(metrics.asset.currentPrice))")
                Spacer()
                miniInfo("持股数量", LedgerFormat.quantity(metrics.asset.quantity), alignRight: true)
            }

            HStack(spacing: 8) {
                ratioPill(
                    label: "占总资产",
                    percent: metrics.assetSharePercent,
                    accent: LedgerTheme.accentBlue,
                    bg: LedgerTheme.accentBlueBg
                )

                if metrics.isProfit {
                    ratioPill(
                        label: "占总盈利",
                        percent: metrics.profitSharePercent,
                        accent: LedgerTheme.profitRed,
                        bg: LedgerTheme.profitRedBg
                    )
                } else if metrics.isLoss {
                    ratioPill(
                        label: "占总亏损",
                        percent: metrics.lossSharePercent,
                        accent: LedgerTheme.lossGreen,
                        bg: LedgerTheme.lossGreenBg
                    )
                } else {
                    ratioPill(
                        label: "盈亏占比",
                        percent: 0,
                        accent: LedgerTheme.textSecondary,
                        bg: Color(white: 0.94)
                    )
                }
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 4, y: 2)
        .onTapGesture { onEdit() }
    }

    private func miniInfo(_ label: String, _ value: String, alignRight: Bool = false) -> some View {
        VStack(alignment: alignRight ? .trailing : .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundColor(LedgerTheme.textSecondary)
            Text(value)
                .font(.caption.weight(.semibold))
                .foregroundColor(LedgerTheme.textPrimary)
        }
    }

    private func ratioPill(label: String, percent: Double, accent: Color, bg: Color) -> some View {
        HStack {
            HStack(spacing: 5) {
                Circle()
                    .fill(accent)
                    .frame(width: 6, height: 6)
                Text(label)
                    .font(.caption2)
                    .foregroundColor(LedgerTheme.textPrimary)
            }
            Spacer()
            Text(String(format: "%.2f%%", percent))
                .font(.caption.weight(.bold))
                .foregroundColor(accent)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(bg)
        .cornerRadius(10)
    }
}
