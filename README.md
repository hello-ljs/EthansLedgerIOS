# Ethan's记账本 (iOS 版)

基于 **Swift 5.9 + SwiftUI (iOS 16+)** 开发的原生 iOS 资产管理应用，与安卓版功能完全一致。

## 核心功能

1. **自定义资产与多维自动核算**
   - 自定义每项资产的名称、类型（股票/ETF、场外基金、其他资产）、代码、建仓成本、最新现价与持股数量，本地 `UserDefaults` 自动持久化。
   - 自动实时计算：
     - **资产总额**（折合人民币 CNY，美元资产同步展示原币种金额）
     - **盈亏金额 & 盈亏百分比**
     - **占总资产的比例**
     - **盈利占总盈利的比例** / **亏损占总亏损的比例**
   - 顶部看板汇总展示**总资产、总建仓成本、累计净盈亏与收益率、总盈利额、总亏损额**及资产占比分布条。

2. **美元资产固定汇率换算**
   - 支持 CNY / USD 币种切换，点击左上角汇率徽章可随时修改固定汇率（支持快捷预设与自定义输入）。

3. **一键自动刷新股票 / 基金最新价格**
   - 点击右上角刷新图标批量拉取最新行情：支持 A 股/ETF（`600519`、`000001`）、港股（`00700`）、美股（`AAPL`）与场外基金（`110011`，腾讯行情 + 东方财富双路兜底）。
   - 添加/编辑弹窗内支持输入代码后点 **「查价」** 自动回填名称和最新价格。

## 如何生成并安装到 iPhone

> 说明：苹果要求 iOS `.ipa` 必须在 macOS + Xcode 环境下编译，Windows 无法本地直接编译 `.ipa`。以下提供两种打包方式：

### 方式一：GitHub Actions 云端 Mac 自动打包（无需拥有 Mac）
1. 将本目录 `EthansLedgerIOS` 推送到任意 GitHub 仓库。
2. 打开仓库的 **Actions** 页面，运行 **Build iOS IPA** 工作流（使用 GitHub 免费提供的 `macos-15` 云端机器）。
3. 构建完成后下载产物 `EthansLedger-iOS-IPA` 中的 `EthansLedger-iOS.ipa`。
4. 在 Windows 上使用 **Sideloadly**、**AltStore** 或 **爱思助手** 将 `.ipa` 自签安装到 iPhone。

### 方式二：在 Mac 上使用 Xcode 本地运行 / 安装
1. 安装 XcodeGen：`brew install xcodegen`
2. 在本目录执行：`xcodegen generate` 生成 `EthansLedgerIOS.xcodeproj`
3. 用 Xcode 打开 `EthansLedgerIOS.xcodeproj`，在 **Signing & Capabilities** 选择您的 Apple ID Team，连接 iPhone 点击 **Run (⌘R)** 即可直接安装到手机。
