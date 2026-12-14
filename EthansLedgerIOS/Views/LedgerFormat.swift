import SwiftUI

enum LedgerTheme {
    static let navyDark = Color(red: 15/255, green: 23/255, blue: 42/255)
    static let navyCard = Color(red: 30/255, green: 41/255, blue: 59/255)
    static let pageBg = Color(red: 243/255, green: 245/255, blue: 249/255)
    static let textPrimary = Color(red: 15/255, green: 23/255, blue: 42/255)
    static let textSecondary = Color(red: 100/255, green: 116/255, blue: 139/255)

    // Chinese market convention: Red = Profit, Green = Loss
    static let profitRed = Color(red: 220/255, green: 38/255, blue: 38/255)
    static let profitRedBg = Color(red: 254/255, green: 226/255, blue: 226/255)
    static let lossGreen = Color(red: 5/255, green: 150/255, blue: 105/255)
    static let lossGreenBg = Color(red: 209/255, green: 250/255, blue: 229/255)
    static let accentBlue = Color(red: 2/255, green: 132/255, blue: 199/255)
    static let accentBlueBg = Color(red: 224/255, green: 242/255, blue: 254/255)
    static let usdAmber = Color(red: 180/255, green: 83/255, blue: 9/255)
    static let usdAmberBg = Color(red: 254/255, green: 243/255, blue: 199/255)

    static let allocationPalette: [Color] = [
        Color(red: 56/255, green: 189/255, blue: 248/255),
        Color(red: 129/255, green: 140/255, blue: 248/255),
        Color(red: 52/255, green: 211/255, blue: 153/255),
        Color(red: 251/255, green: 191/255, blue: 36/255),
        Color(red: 248/255, green: 113/255, blue: 113/255),
        Color(red: 167/255, green: 139/255, blue: 250/255)
    ]
}

enum LedgerFormat {
    private static let moneyFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        f.locale = Locale(identifier: "en_US")
        return f
    }()

    static func money(_ value: Double) -> String {
        moneyFormatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }

    static func signedMoney(_ value: Double) -> String {
        let sign = value > 1e-6 ? "+" : (value < -1e-6 ? "-" : "")
        return "\(sign)¥\(money(abs(value)))"
    }

    static func signedPercent(_ value: Double) -> String {
        let sign = value > 1e-6 ? "+" : ""
        return String(format: "%@%.2f%%", sign, value)
    }

    static func price(_ value: Double) -> String {
        let s = String(format: "%.4f", value)
        var trimmed = s
        while trimmed.hasSuffix("0") && trimmed.contains(".") {
            let afterDot = trimmed.split(separator: ".").last?.count ?? 0
            if afterDot <= 2 { break }
            trimmed.removeLast()
        }
        return trimmed
    }

    static func editable(_ value: Double) -> String {
        var s = String(format: "%.4f", value)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s
    }

    static func quantity(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1.0) == 0 {
            let f = NumberFormatter()
            f.numberStyle = .decimal
            f.maximumFractionDigits = 0
            return f.string(from: NSNumber(value: value)) ?? String(format: "%.0f", value)
        }
        return editable(value)
    }
}
