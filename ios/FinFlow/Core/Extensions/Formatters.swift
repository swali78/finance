import Foundation
import SwiftUI

struct SupportedCurrency: Identifiable, Hashable {
    let code: String
    let name: String
    let symbol: String
    var id: String { code }
}

enum CurrencyList {
    static let all: [SupportedCurrency] = [
        SupportedCurrency(code: "USD", name: "US Dollar", symbol: "$"),
        SupportedCurrency(code: "EUR", name: "Euro", symbol: "€"),
        SupportedCurrency(code: "GBP", name: "British Pound", symbol: "£"),
        SupportedCurrency(code: "JPY", name: "Japanese Yen", symbol: "¥"),
        SupportedCurrency(code: "CNY", name: "Chinese Yuan", symbol: "¥"),
        SupportedCurrency(code: "INR", name: "Indian Rupee", symbol: "₹"),
        SupportedCurrency(code: "SAR", name: "Saudi Riyal", symbol: "﷼"),
        SupportedCurrency(code: "AED", name: "UAE Dirham", symbol: "د.إ"),
        SupportedCurrency(code: "AUD", name: "Australian Dollar", symbol: "A$"),
        SupportedCurrency(code: "BRL", name: "Brazilian Real", symbol: "R$"),
        SupportedCurrency(code: "CAD", name: "Canadian Dollar", symbol: "CA$"),
        SupportedCurrency(code: "CHF", name: "Swiss Franc", symbol: "CHF"),
        SupportedCurrency(code: "CLP", name: "Chilean Peso", symbol: "$"),
        SupportedCurrency(code: "COP", name: "Colombian Peso", symbol: "$"),
        SupportedCurrency(code: "CZK", name: "Czech Koruna", symbol: "Kč"),
        SupportedCurrency(code: "DKK", name: "Danish Krone", symbol: "kr"),
        SupportedCurrency(code: "EGP", name: "Egyptian Pound", symbol: "E£"),
        SupportedCurrency(code: "HKD", name: "Hong Kong Dollar", symbol: "HK$"),
        SupportedCurrency(code: "HUF", name: "Hungarian Forint", symbol: "Ft"),
        SupportedCurrency(code: "IDR", name: "Indonesian Rupiah", symbol: "Rp"),
        SupportedCurrency(code: "ILS", name: "Israeli Shekel", symbol: "₪"),
        SupportedCurrency(code: "KRW", name: "South Korean Won", symbol: "₩"),
        SupportedCurrency(code: "KWD", name: "Kuwaiti Dinar", symbol: "د.ك"),
        SupportedCurrency(code: "MXN", name: "Mexican Peso", symbol: "MX$"),
        SupportedCurrency(code: "MYR", name: "Malaysian Ringgit", symbol: "RM"),
        SupportedCurrency(code: "NGN", name: "Nigerian Naira", symbol: "₦"),
        SupportedCurrency(code: "NOK", name: "Norwegian Krone", symbol: "kr"),
        SupportedCurrency(code: "NZD", name: "New Zealand Dollar", symbol: "NZ$"),
        SupportedCurrency(code: "OMR", name: "Omani Rial", symbol: "ر.ع."),
        SupportedCurrency(code: "PEN", name: "Peruvian Sol", symbol: "S/"),
        SupportedCurrency(code: "PHP", name: "Philippine Peso", symbol: "₱"),
        SupportedCurrency(code: "PKR", name: "Pakistani Rupee", symbol: "₨"),
        SupportedCurrency(code: "PLN", name: "Polish Zloty", symbol: "zł"),
        SupportedCurrency(code: "QAR", name: "Qatari Riyal", symbol: "ر.ق"),
        SupportedCurrency(code: "RON", name: "Romanian Leu", symbol: "lei"),
        SupportedCurrency(code: "RUB", name: "Russian Ruble", symbol: "₽"),
        SupportedCurrency(code: "SEK", name: "Swedish Krona", symbol: "kr"),
        SupportedCurrency(code: "SGD", name: "Singapore Dollar", symbol: "S$"),
        SupportedCurrency(code: "THB", name: "Thai Baht", symbol: "฿"),
        SupportedCurrency(code: "TRY", name: "Turkish Lira", symbol: "₺"),
        SupportedCurrency(code: "TWD", name: "Taiwan Dollar", symbol: "NT$"),
        SupportedCurrency(code: "UAH", name: "Ukrainian Hryvnia", symbol: "₴"),
        SupportedCurrency(code: "VND", name: "Vietnamese Dong", symbol: "₫"),
        SupportedCurrency(code: "ZAR", name: "South African Rand", symbol: "R"),
        SupportedCurrency(code: "BHD", name: "Bahraini Dinar", symbol: "BD"),
        SupportedCurrency(code: "BGN", name: "Bulgarian Lev", symbol: "лв"),
        SupportedCurrency(code: "HRK", name: "Croatian Kuna", symbol: "kn"),
        SupportedCurrency(code: "ISK", name: "Icelandic Krona", symbol: "kr"),
        SupportedCurrency(code: "JOD", name: "Jordanian Dinar", symbol: "JD"),
        SupportedCurrency(code: "LKR", name: "Sri Lankan Rupee", symbol: "Rs"),
    ]
}

enum Money {
    /// The user's active currency code. Updated when user changes currency in Settings.
    nonisolated(unsafe) static var activeCurrency: String = "USD"

    private static let formatterCache = NSCache<NSString, NumberFormatter>()

    static func formatter(for currencyCode: String) -> NumberFormatter {
        let key = currencyCode as NSString
        if let cached = formatterCache.object(forKey: key) { return cached }
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = currencyCode
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        formatterCache.setObject(f, forKey: key)
        return f
    }

    static func format(_ value: Double, currencyCode: String? = nil) -> String {
        let code = currencyCode ?? activeCurrency
        return formatter(for: code).string(from: NSNumber(value: value)) ?? "—"
    }

    static func signedFormat(_ value: Double, positivePrefix: String = "+", currencyCode: String? = nil) -> String {
        let code = currencyCode ?? activeCurrency
        let absPart = format(abs(value), currencyCode: code)
        if value > 0 { return "\(positivePrefix)\(absPart)" }
        if value < 0 { return "-\(absPart)" }
        return absPart
    }

    static func symbol(for currencyCode: String) -> String {
        CurrencyList.all.first(where: { $0.code == currencyCode })?.symbol ?? currencyCode
    }
}

enum RelativeDay {
    static func title(for date: Date, now: Date = Date()) -> String {
        let cal = Calendar(identifier: .gregorian)
        let d0 = cal.startOfDay(for: now)
        let d1 = cal.startOfDay(for: date)
        let days = cal.dateComponents([.day], from: d1, to: d0).day ?? 0
        switch days {
        case 0: return "TODAY"
        case 1: return "YESTERDAY"
        default:
            let f = DateFormatter()
            f.dateFormat = "dd MMMM"
            return f.string(from: date).uppercased()
        }
    }
}

enum TimeOfDay {
    static func greeting(for date: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5..<12:  return "GOOD MORNING"
        case 12..<17: return "GOOD AFTERNOON"
        case 17..<22: return "GOOD EVENING"
        default:      return "GOOD EVENING"
        }
    }
}

extension Date {
    func timeHHmm() -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: self)
    }
}

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")

        var rgb: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }

        let r = Double((rgb & 0xFF0000) >> 16) / 255.0
        let g = Double((rgb & 0x00FF00) >> 8) / 255.0
        let b = Double(rgb & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
