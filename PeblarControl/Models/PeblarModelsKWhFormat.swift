import Foundation

/// Locale-aware kWh display (3 fraction digits, grouping). Mirrors `PeblarMeterNumberFormat.kWhString3`
/// so `PeblarModels` can format energy without depending on app-only utilities.
enum PeblarModelsKWhFormat {

    private static let kWh3: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 3
        f.maximumFractionDigits = 3
        f.usesGroupingSeparator = true
        return f
    }()

    static func kWhString3(_ kWh: Double) -> String {
        kWh3.string(from: NSNumber(value: kWh)) ?? String(format: "%.3f", kWh)
    }
}
