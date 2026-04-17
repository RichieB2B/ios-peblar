import WidgetKit
import SwiftUI
import AppIntents

/// Matches the widget extension’s `CFBundleDisplayName` from localized `InfoPlist.strings`.
private enum WidgetDisplayName {
    static var localized: String {
        if let localized = Bundle.main.localizedInfoDictionary?["CFBundleDisplayName"] as? String,
           !localized.isEmpty { return localized }
        if let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String,
           !name.isEmpty { return name }
        return "Control my Peblar"
    }
}

// MARK: - Timeline Entry

struct PeblarEntry: TimelineEntry {
    let date: Date
    let meter: PeblarMeter?
    let evInterface: PeblarEVInterface?
    let errorMessage: String?

    static let placeholder = PeblarEntry(date: Date(), meter: nil, evInterface: nil, errorMessage: nil)
}

// MARK: - Timeline Provider

struct PeblarWidgetProvider: TimelineProvider {

    private static let keychainPasswordProvider: PeblarPasswordProvider = { host in
        guard let creds = KeychainService.loadCredentials(),
              creds.host.trimmingCharacters(in: .whitespaces) == host else {
            return nil
        }
        return creds.password
    }

    func placeholder(in context: Context) -> PeblarEntry { .placeholder }

    func getSnapshot(in context: Context, completion: @escaping (PeblarEntry) -> Void) {
        Task { @MainActor in completion(await fetchEntry()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PeblarEntry>) -> Void) {
        Task { @MainActor in
            let entry = await fetchEntry()
            let next = Calendar.current.date(byAdding: .minute, value: 5, to: Date())!
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    @MainActor
    private func fetchEntry() async -> PeblarEntry {
        guard let creds = KeychainService.loadCredentials() else {
            return PeblarEntry(date: Date(), meter: nil, evInterface: nil,
                               errorMessage: "Open app to connect")
        }
        do {
            let session = PeblarSession(host: creds.host, passwordProvider: Self.keychainPasswordProvider)
            try await session.login(password: creds.password)
            let token = try await session.apiToken()
            let api = PeblarAPIClient(
                host: creds.host,
                token: token,
                passwordProvider: Self.keychainPasswordProvider
            )
            async let meter = api.meter()
            async let ev = api.evInterface()
            return PeblarEntry(date: Date(), meter: try await meter, evInterface: try await ev,
                               errorMessage: nil)
        } catch {
            return PeblarEntry(date: Date(), meter: nil, evInterface: nil,
                               errorMessage: "Charger unreachable")
        }
    }
}

// MARK: - Entry View (dispatches by family)

struct PeblarWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    let entry: PeblarEntry

    var body: some View {
        switch family {
        case .systemSmall:  SmallWidgetView(entry: entry)
        case .systemMedium: MediumWidgetView(entry: entry)
        case .systemLarge:  LargeWidgetView(entry: entry)
        default:            SmallWidgetView(entry: entry)
        }
    }
}

// MARK: - Small (2×2)

private struct SmallWidgetView: View {
    let entry: PeblarEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image(systemName: "bolt.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.orange)
                Spacer()
                Button(intent: RefreshWidgetIntent()) {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 6)

            if let msg = entry.errorMessage {
                Text(msg)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(entry.evInterface?.cpState.displayName ?? "—")
                    .font(.subheadline.bold())
                    .foregroundStyle(stateColor)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)

                Spacer()

                if let m = entry.meter {
                    Text("\(PeblarMeterNumberFormat.wattsString(m.powerTotal)) W")
                        .font(.title2.monospacedDigit().bold())
                    Text("\(PeblarMeterNumberFormat.kWhString2(m.energySessionKWh)) kWh")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 0)

            Text(entry.date, style: .time)
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(.top, 4)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }

    var stateColor: Color { evStateColor(entry.evInterface?.cpState) }
}

// MARK: - Medium (4×2)

private struct MediumWidgetView: View {
    let entry: PeblarEntry

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Label("EV Status", systemImage: "ev.plug.ac.type.2.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                if let msg = entry.errorMessage {
                    Text(msg)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text(entry.evInterface?.cpState.displayName ?? "—")
                        .font(.headline.bold())
                        .foregroundStyle(stateColor)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)

                    if let ev = entry.evInterface {
                        Text("Limit \(PeblarMeterNumberFormat.ampsString1(Double(ev.chargeCurrentLimit) / 1000)) A")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        if let lock = ev.lockStateDisplay {
                            Text("Lock: \(lock)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()

                HStack(spacing: 6) {
                    Text(entry.date, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Button(intent: RefreshWidgetIntent()) {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            if let m = entry.meter {
                VStack(alignment: .leading, spacing: 10) {
                    MiniMetric(label: "Power", value: "\(PeblarMeterNumberFormat.wattsString(m.powerTotal)) W")
                    MiniMetric(label: "Session", value: "\(PeblarMeterNumberFormat.kWhString2(m.energySessionKWh)) kWh")
                    MiniMetric(label: "Current", value: "\(PeblarMeterNumberFormat.ampsString1(m.totalCurrentAmps)) A")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else if entry.errorMessage == nil {
                ProgressView().frame(maxWidth: .infinity)
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }

    var stateColor: Color { evStateColor(entry.evInterface?.cpState) }
}

// MARK: - Large (4×4)

private struct LargeWidgetView: View {
    let entry: PeblarEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label {
                    Text(verbatim: WidgetDisplayName.localized)
                } icon: {
                    Image(systemName: "bolt.fill")
                }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 6) {
                    Text(entry.date, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Button(intent: RefreshWidgetIntent()) {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                }
            }

            if let msg = entry.errorMessage {
                Spacer()
                Text(msg).font(.subheadline).foregroundStyle(.secondary)
                Spacer()
            } else {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.evInterface?.cpState.displayName ?? "—")
                            .font(.title2.bold())
                            .foregroundStyle(stateColor)
                        if let ev = entry.evInterface {
                            Text("Limit \(PeblarMeterNumberFormat.ampsString1(Double(ev.chargeCurrentLimit) / 1000)) A  ·  \(ev.chargeCurrentLimitSource.rawValue)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            if let lock = ev.lockStateDisplay {
                                Text("Cable lock: \(lock)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    Spacer()
                    Image(systemName: entry.evInterface?.cpState == .charging ? "bolt.circle.fill" : "bolt.circle")
                        .font(.system(size: 44))
                        .foregroundStyle(stateColor)
                }

                Divider()

                if let m = entry.meter {
                    HStack(spacing: 0) {
                        WideMetric(value: PeblarMeterNumberFormat.wattsString(m.powerTotal), unit: "W", label: "Power")
                        WideMetric(value: PeblarMeterNumberFormat.kWhString2(m.energySessionKWh), unit: "kWh", label: "Session")
                        WideMetric(value: PeblarMeterNumberFormat.ampsString1(m.totalCurrentAmps), unit: "A", label: "Current")
                    }

                    Divider()

                    HStack {
                        PhaseCol(phase: "L1", power: m.powerPhase1, current: m.currentPhase1)
                        Spacer()
                        PhaseCol(phase: "L2", power: m.powerPhase2, current: m.currentPhase2)
                        Spacer()
                        PhaseCol(phase: "L3", power: m.powerPhase3, current: m.currentPhase3)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }

    var stateColor: Color { evStateColor(entry.evInterface?.cpState) }
}

// MARK: - Shared helpers

private func evStateColor(_ state: CPState?) -> Color {
    switch state {
    case .charging:            return .green
    case .chargingSuspended:   return .yellow
    case .noEVConnected, .none: return .secondary
    case .error, .fault, .invalid: return .red
    default:                   return .orange
    }
}

private struct MiniMetric: View {
    let label: String; let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.subheadline.monospacedDigit().bold())
        }
    }
}

private struct WideMetric: View {
    let value: String; let unit: String; let label: String
    var body: some View {
        VStack(spacing: 2) {
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value).font(.title3.monospacedDigit().bold())
                Text(unit).font(.caption2).foregroundStyle(.secondary)
            }
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct PhaseCol: View {
    let phase: String; let power: Int; let current: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(phase).font(.caption2.bold()).foregroundStyle(.secondary)
            Text("\(PeblarMeterNumberFormat.wattsString(power)) W").font(.caption.monospacedDigit())
            Text("\(PeblarMeterNumberFormat.ampsString1(Double(current) / 1000)) A").font(.caption2).foregroundStyle(.secondary)
        }
    }
}

// MARK: - Refresh Intent

struct RefreshWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "Refresh Peblar Widget"
    static var description = IntentDescription("Fetches the latest data from your Peblar charger.")

    func perform() async throws -> some IntentResult {
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

// MARK: - Widget

struct PeblarStatusWidget: Widget {
    let kind = "PeblarStatusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PeblarWidgetProvider()) { entry in
            PeblarWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Peblar Charger Status")
        .description("Live EV status, power, and energy from your Peblar charger.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

// MARK: - Bundle Entry Point

@main
struct PeblarWidgetBundle: WidgetBundle {
    var body: some Widget {
        PeblarStatusWidget()
    }
}
