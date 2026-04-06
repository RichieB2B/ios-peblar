import Foundation

/// Locale-aware `NumberFormatter` helpers for meter-related values (grouping, fractions).
enum PeblarMeterNumberFormat {

    private static let watts: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 0
        f.usesGroupingSeparator = true
        return f
    }()

    private static let kWh2: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        f.usesGroupingSeparator = true
        return f
    }()

    private static let kWh3: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 3
        f.maximumFractionDigits = 3
        f.usesGroupingSeparator = true
        return f
    }()

    private static let amps1: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 1
        f.maximumFractionDigits = 1
        f.usesGroupingSeparator = true
        return f
    }()

    private static let amps2: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        f.usesGroupingSeparator = true
        return f
    }()

    private static let amps3: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 3
        f.maximumFractionDigits = 3
        f.usesGroupingSeparator = true
        return f
    }()

    private static let volts: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 0
        f.usesGroupingSeparator = true
        return f
    }()

    static func wattsString(_ value: Int) -> String {
        string(from: value, watts, fallback: "%d")
    }

    /// Whole number with grouping (e.g. session counts).
    static func integerString(_ value: Int) -> String {
        wattsString(value)
    }

    static func kWhString2(_ value: Double) -> String {
        string(from: value, kWh2, fallback: "%.2f")
    }

    /// Keep behavior aligned with `PeblarModelsKWhFormat.kWhString3` (SPM `PeblarModels` duplicate).
    static func kWhString3(_ value: Double) -> String {
        string(from: value, kWh3, fallback: "%.3f")
    }

    static func ampsString1(_ value: Double) -> String {
        string(from: value, amps1, fallback: "%.1f")
    }

    static func ampsString2(_ value: Double) -> String {
        string(from: value, amps2, fallback: "%.2f")
    }

    static func ampsString3(_ value: Double) -> String {
        string(from: value, amps3, fallback: "%.3f")
    }

    static func voltsString(_ value: Int) -> String {
        string(from: value, volts, fallback: "%d")
    }

    private static func string(from value: some BinaryInteger, _ formatter: NumberFormatter, fallback: String) -> String {
        let v = Int64(truncatingIfNeeded: value)
        return formatter.string(from: NSNumber(value: v)) ?? String(format: fallback, v)
    }

    private static func string(from value: Double, _ formatter: NumberFormatter, fallback: String) -> String {
        formatter.string(from: NSNumber(value: value)) ?? String(format: fallback, value)
    }
}
