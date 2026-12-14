import SwiftUI

struct ExchangeRateSheet: View {
    let currentRate: Double
    let onSave: (Double) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var rateText: String = ""
    @State private var errorMsg: String?

    private let presets: [Double] = [7.00, 7.15, 7.25, 7.30]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("例如 7.25", text: $rateText)
                        .keyboardType(.decimalPad)
                    if let errorMsg {
                        Text(errorMsg)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                } header: {
                    Text("美元兑人民币固定汇率 (1 USD = ? CNY)")
                } footer: {
                    Text("所有美元 (USD) 资产将按此固定汇率折算为人民币 (CNY) 参与总资产及盈亏占比计算。")
                }

                Section("快捷预设") {
                    HStack(spacing: 10) {
                        ForEach(presets, id: \.self) { preset in
                            Button {
                                rateText = String(format: "%.2f", preset)
                                errorMsg = nil
                            } label: {
                                Text(String(format: "%.2f", preset))
                                    .font(.subheadline.weight(.medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(LedgerTheme.accentBlueBg)
                                    .foregroundColor(LedgerTheme.accentBlue)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("设置固定汇率")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if let val = Double(rateText.trimmingCharacters(in: .whitespaces)), val > 0 {
                            onSave(val)
                            dismiss()
                        } else {
                            errorMsg = "请输入大于 0 的有效汇率"
                        }
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                rateText = LedgerFormat.editable(currentRate)
            }
        }
    }
}
