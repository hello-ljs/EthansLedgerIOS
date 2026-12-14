import Foundation

struct QuoteResult: Equatable {
    let queryCode: String
    let name: String
    let price: Double
}

/// Fetches latest stock (A-share / HK / US / ETF) and mutual fund prices
/// from Tencent Finance (qt.gtimg.cn) with Eastmoney fallback for mutual funds.
enum QuoteService {

    static func normalizeSymbol(_ rawSymbol: String, assetType: AssetType) -> String? {
        let trimmed = rawSymbol.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let lower = trimmed.lowercased()
        if lower.hasPrefix("sh") || lower.hasPrefix("sz") || lower.hasPrefix("bj")
            || lower.hasPrefix("hk") || lower.hasPrefix("jj") {
            return lower
        }
        if lower.hasPrefix("us") && trimmed.count > 2 {
            let suffix = trimmed.dropFirst(2).uppercased()
            return "us\(suffix)"
        }

        let digitsOnly = trimmed.filter { $0.isNumber }
        if assetType == .fund {
            return digitsOnly.count == 6 ? "jj\(digitsOnly)" : nil
        }

        if digitsOnly.count == trimmed.count {
            switch digitsOnly.count {
            case 6:
                guard let first = digitsOnly.first else { return nil }
                if first == "6" || first == "5" || first == "9" { return "sh\(digitsOnly)" }
                if first == "4" || first == "8" { return "bj\(digitsOnly)" }
                return "sz\(digitsOnly)"
            case 5:
                return "hk\(digitsOnly)"
            default:
                return nil
            }
        }

        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: ".-"))
        if trimmed.unicodeScalars.allSatisfy({ allowed.contains($0) }) {
            return "us\(trimmed.uppercased())"
        }

        return nil
    }

    static func fetchQuotes(for assets: [AssetItem]) async -> [String: QuoteResult] {
        var queryToIds: [String: [String]] = [:]
        var fundFallback: [(assetId: String, fcode: String)] = []

        for asset in assets {
            guard asset.assetType != .other,
                  let query = normalizeSymbol(asset.symbol, assetType: asset.assetType) else {
                continue
            }
            queryToIds[query, default: []].append(asset.id)
            if query.hasPrefix("jj") {
                fundFallback.append((asset.id, String(query.dropFirst(2))))
            }
        }

        guard !queryToIds.isEmpty else { return [:] }

        var results: [String: QuoteResult] = [:]
        let allQueries = Array(queryToIds.keys)

        // Batch in chunks of 30
        for start in stride(from: 0, to: allQueries.count, by: 30) {
            let end = min(start + 30, allQueries.count)
            let batch = allQueries[start..<end].joined(separator: ",")
            if let url = URL(string: "https://qt.gtimg.cn/q=\(batch)"),
               let body = await httpGet(url: url, gbk: true) {
                let parsed = parseTencentResponse(body)
                for (qCode, quote) in parsed {
                    for id in queryToIds[qCode] ?? [] {
                        results[id] = quote
                    }
                }
            }
        }

        // Eastmoney fallback for mutual funds
        let missingFunds = fundFallback.filter { results[$0.assetId] == nil }
        if !missingFunds.isEmpty {
            let fcodes = Array(Set(missingFunds.map { $0.fcode })).joined(separator: ",")
            let emStr = "https://fundmobapi.eastmoney.com/FundMNewApi/FundMNFInfo?pageIndex=1&pageSize=50&plat=iOS&appType=ttjj&product=EFund&Version=1&deviceid=123456&Fcodes=\(fcodes)"
            if let url = URL(string: emStr),
               let jsonBody = await httpGet(url: url, gbk: false) {
                let emQuotes = parseEastmoneyFundResponse(jsonBody)
                for (assetId, fcode) in missingFunds {
                    if let q = emQuotes[fcode] {
                        results[assetId] = q
                    }
                }
            }
        }

        return results
    }

    static func fetchSingleQuote(rawSymbol: String, assetType: AssetType) async -> QuoteResult? {
        guard let queryCode = normalizeSymbol(rawSymbol, assetType: assetType) else { return nil }
        if let url = URL(string: "https://qt.gtimg.cn/q=\(queryCode)"),
           let body = await httpGet(url: url, gbk: true),
           let quote = parseTencentResponse(body)[queryCode] {
            return quote
        }

        if queryCode.hasPrefix("jj") {
            let fcode = String(queryCode.dropFirst(2))
            let emStr = "https://fundmobapi.eastmoney.com/FundMNewApi/FundMNFInfo?pageIndex=1&pageSize=5&plat=iOS&appType=ttjj&product=EFund&Version=1&deviceid=123456&Fcodes=\(fcode)"
            if let url = URL(string: emStr),
               let jsonBody = await httpGet(url: url, gbk: false) {
                return parseEastmoneyFundResponse(jsonBody)[fcode]
            }
        }
        return nil
    }

    static func parseTencentResponse(_ body: String) -> [String: QuoteResult] {
        var result: [String: QuoteResult] = [:]
        let pattern = #"v_([a-zA-Z0-9._-]+)="([^"]*)""#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return result }

        let nsBody = body as NSString
        let matches = regex.matches(in: body, range: NSRange(location: 0, length: nsBody.length))
        for match in matches {
            guard match.numberOfRanges >= 3 else { continue }
            let queryCode = nsBody.substring(with: match.range(at: 1))
            let payload = nsBody.substring(with: match.range(at: 2))
            if payload.isEmpty { continue }

            let parts = payload.components(separatedBy: "~")
            if queryCode.hasPrefix("jj") {
                if parts.count > 5,
                   let nav = Double(parts[5].trimmingCharacters(in: .whitespaces)),
                   nav > 0 {
                    result[queryCode] = QuoteResult(
                        queryCode: queryCode,
                        name: parts[1].trimmingCharacters(in: .whitespaces),
                        price: nav
                    )
                }
            } else {
                if parts.count > 3,
                   let price = Double(parts[3].trimmingCharacters(in: .whitespaces)),
                   price > 0 {
                    result[queryCode] = QuoteResult(
                        queryCode: queryCode,
                        name: parts[1].trimmingCharacters(in: .whitespaces),
                        price: price
                    )
                }
            }
        }
        return result
    }

    static func parseEastmoneyFundResponse(_ jsonBody: String) -> [String: QuoteResult] {
        var result: [String: QuoteResult] = [:]
        guard let data = jsonBody.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let datas = root["Datas"] as? [[String: Any]] else {
            return result
        }

        for item in datas {
            guard let fcode = item["FCODE"] as? String, !fcode.isEmpty else { continue }
            let name = (item["SHORTNAME"] as? String) ?? fcode
            let gsz = (item["GSZ"] as? String).flatMap(Double.init)
            let nav = (item["NAV"] as? String).flatMap(Double.init)
            let price: Double? = {
                if let g = gsz, g > 0 { return g }
                if let n = nav, n > 0 { return n }
                return nil
            }()
            if let validPrice = price {
                result[fcode] = QuoteResult(queryCode: "jj\(fcode)", name: name, price: validPrice)
            }
        }
        return result
    }

    private static func httpGet(url: URL, gbk: Bool) async -> String? {
        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            if gbk {
                let gbkEncoding = String.Encoding(
                    rawValue: CFStringConvertEncodingToNSStringEncoding(
                        CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)
                    )
                )
                return String(data: data, encoding: gbkEncoding) ?? String(data: data, encoding: .utf8)
            }
            return String(data: data, encoding: .utf8)
        } catch {
            return nil
        }
    }
}
