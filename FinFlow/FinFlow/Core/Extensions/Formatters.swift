import Foundation

enum Money {
    static let `default` = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencySymbol = "$"
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f
    }()

    static func format(_ value: Double, currencyCode: String = "USD") -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = currencyCode
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f.string(from: NSNumber(value: value)) ?? "—"
    }

    static func signedFormat(_ value: Double, positivePrefix: String = "+", currencyCode: String = "USD") -> String {
        let absPart = format(abs(value), currencyCode: currencyCode)
        if value > 0 { return "\(positivePrefix)\(absPart)" }
        if value < 0 { return "-\(absPart)" }
        return absPart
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
