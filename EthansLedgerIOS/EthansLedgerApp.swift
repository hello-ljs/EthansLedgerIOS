import SwiftUI

@main
struct EthansLedgerApp: App {
    @StateObject private var viewModel = PortfolioViewModel()

    var body: some Scene {
        WindowGroup {
            LedgerView(viewModel: viewModel)
        }
    }
}
