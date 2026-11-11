import SwiftUI
import CryptoKit
import Security

struct SystemInfoView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var info: PeblarSystemInformation?
    @State private var isLoading = false
    @State private var loadError: String?
    @State private var selectedPublicKey: String?

    private var peblarAppVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    private var peblarAppBuild: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
    }

    var body: some View {
        Group {
            if let info {
                List {
                    if let err = loadError {
                        LoadErrorCallout(message: err) {
                            Task { await load() }
                        }
                    }
                    appSection
                    Section("Product") {
                        LabeledContent("Vendor", value: info.productVendorName)
                        LabeledContent("Model", value: info.productModelName)
                        LabeledContent("Part number", value: info.productNumber)
                        LabeledContent("Serial number", value: info.productSerialNumber)
                        LabeledContent("Customer ID", value: info.customerId)
                        if let pub = info.customerUpdatePackagePubKey?.trimmingCharacters(in: .whitespacesAndNewlines),
                           !pub.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Customer update package public key")
                                    Spacer()
                                    Button {
                                        selectedPublicKey = pub
                                    } label: {
                                        Image(systemName: "info.circle")
                                    }
                                    .accessibilityLabel("Public key details")
                                }
                                Text(pub)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                            }
                        }
                    }

                    Section("Firmware") {
                        LabeledContent("Firmware version", value: info.firmwareVersion)
                        LabeledContent("Meter firmware", value: info.meterFirmwareVersion)
                        LabeledContent("HW/FW compatibility", value: info.hardwareFirmwareCompatibility)
                    }

                    Section("Mainboard") {
                        LabeledContent("Part number", value: info.mainboardPartNumber)
                        LabeledContent("Serial number", value: info.mainboardSerialNumber)
                        LabeledContent("Hostname", value: info.hostname)
                    }

                    Section("Network") {
                        LabeledContent("Ethernet MAC", value: info.ethernetMacAddress)
                        LabeledContent("WLAN MAC (STA)", value: info.wlanMacAddress)
                        LabeledContent("WLAN MAC (AP)", value: info.wlanApMacAddress)
                    }

                    Section("Hardware Capabilities") {
                        capabilityRow("BOP", info.hardwareHasBop)
                        capabilityRow("Buzzer", info.hardwareHasBuzzer)
                        capabilityRow("Eichrecht marking", info.hardwareHasEichrechtLaserMarking)
                        capabilityRow("Ethernet", info.hardwareHasEthernet)
                        capabilityRow("LED", info.hardwareHasLed)
                        capabilityRow("LTE", info.hardwareHasLte)
                        capabilityRow("Meter", info.hardwareHasMeter)
                        capabilityRow("Meter display", info.hardwareHasMeterDisplay)
                        capabilityRow("PLC", info.hardwareHasPlc)
                        capabilityRow("RFID", info.hardwareHasRfid)
                        capabilityRow("RS485", info.hardwareHasRs485)
                        capabilityRow("Socket", info.hardwareHasSocket)
                        capabilityRow("TPM", info.hardwareHasTpm)
                        capabilityRow("WLAN", info.hardwareHasWlan)
                    }

                    Section("Hardware Ratings") {
                        LabeledContent("Max current", value: "\(info.hardwareMaxCurrent) A")
                        LabeledContent(
                            "Fixed cable rating",
                            value: info.hardwareFixedCableRating.map { "\($0) A" } ?? "—"
                        )
                        LabeledContent("Phase support", value: info.hardwareOneOrThreePhase == 1 ? "Single phase" : "Three phase")
                        capabilityRow("Can change phases", info.canChangeChargingPhases)
                        capabilityRow("Can charge 1-phase", info.canChargeSinglePhase)
                        capabilityRow("Can charge 3-phase", info.canChargeThreePhases)
                    }
                }
            } else if isLoading {
                List {
                    appSection
                    Section {
                        ProgressView("Loading system information…")
                    }
                }
            } else if let err = loadError {
                List {
                    appSection
                    LoadErrorCallout(message: err) {
                        Task { await load() }
                    }
                }
            } else {
                List {
                    appSection
                    Section {
                        ContentUnavailableView(
                            "No Data",
                            systemImage: "info.circle",
                            description: Text(
                                appEnv.session == nil
                                    ? "Connect to a charger, then pull to refresh or use the refresh button."
                                    : "Pull to refresh or tap the refresh button."
                            )
                        )
                        .frame(maxWidth: .infinity)
                        .listRowInsets(EdgeInsets())
                    }
                }
            }
        }
        .navigationTitle("System Info")
        .sheet(isPresented: Binding(
            get: { selectedPublicKey != nil },
            set: { if !$0 { selectedPublicKey = nil } }
        )) {
            if let selectedPublicKey {
                PublicKeyDetailsView(pem: selectedPublicKey)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await load() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .refreshable {
            await load()
        }
        .task { await load() }
    }

    @ViewBuilder
    private var appSection: some View {
        Section {
            LabeledContent("Version", value: peblarAppVersion)
            LabeledContent("Build", value: peblarAppBuild)
        } header: {
            Text(String(format: String(localized: String.LocalizationValue("%@ App")), locale: .current, AppDisplayName.localized))
        }
    }

    @ViewBuilder
    private func capabilityRow(_ label: String, _ value: Bool) -> some View {
        HStack {
            Text(label)
            Spacer()
            Image(systemName: value ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(value ? .green : .secondary)
        }
    }

    private func load() async {
        guard let session = appEnv.session else { return }
        isLoading = true
        loadError = nil
        do {
            info = try await session.systemInformation()
        } catch {
            PeblarErrorPresentation.log(error, context: "SystemInfoView.load")
            loadError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
        isLoading = false
    }
}

struct PublicKeyDetails {
    let algorithm: String
    let keySize: Int
    let fingerprint: String

    init?(pem: String) {
        let begin = "-----BEGIN PUBLIC KEY-----"
        let end = "-----END PUBLIC KEY-----"
        guard let start = pem.range(of: begin), let finish = pem.range(of: end),
              start.upperBound <= finish.lowerBound else { return nil }
        let encoded = pem[start.upperBound..<finish.lowerBound].filter { !$0.isWhitespace }
        guard let der = Data(base64Encoded: String(encoded)) else { return nil }
        var outer = DERReader(bytes: Array(der))
        guard let sequence = outer.read(tag: 0x30), outer.isAtEnd else { return nil }
        var content = DERReader(bytes: sequence)
        guard let algorithmSequence = content.read(tag: 0x30),
              let bits = content.read(tag: 0x03), content.isAtEnd,
              bits.first == 0, bits.count > 1 else { return nil }
        var algorithmReader = DERReader(bytes: algorithmSequence)
        guard let oid = algorithmReader.read(tag: 0x06) else { return nil }
        let keyType: CFString
        if oid == [0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x01, 0x01] {
            algorithm = "RSA"
            keyType = kSecAttrKeyTypeRSA
        } else if oid == [0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01] {
            algorithm = "EC"
            keyType = kSecAttrKeyTypeECSECPrimeRandom
        } else {
            return nil
        }
        let attributes: [CFString: Any] = [
            kSecAttrKeyType: keyType,
            kSecAttrKeyClass: kSecAttrKeyClassPublic
        ]
        guard let key = SecKeyCreateWithData(Data(bits.dropFirst()) as CFData, attributes as CFDictionary, nil),
              let keyAttributes = SecKeyCopyAttributes(key) as? [CFString: Any],
              let size = keyAttributes[kSecAttrKeySizeInBits] as? Int else { return nil }
        keySize = size
        fingerprint = SHA256.hash(data: der).map { String(format: "%02X", $0) }.joined(separator: ":")
    }
}

private struct DERReader {
    let bytes: [UInt8]
    private var offset = 0
    init(bytes: [UInt8]) { self.bytes = bytes }
    var isAtEnd: Bool { offset == bytes.count }

    mutating func read(tag: UInt8) -> [UInt8]? {
        guard offset + 2 <= bytes.count, bytes[offset] == tag else { return nil }
        offset += 1
        let first = Int(bytes[offset])
        offset += 1
        var length = first
        if first & 0x80 != 0 {
            let count = first & 0x7f
            guard count > 0, count <= 4, count <= bytes.count - offset else { return nil }
            length = 0
            for _ in 0..<count {
                length = (length << 8) | Int(bytes[offset])
                offset += 1
            }
        }
        guard length <= bytes.count - offset else { return nil }
        let value = Array(bytes[offset..<(offset + length)])
        offset += length
        return value
    }
}

private struct PublicKeyDetailsView: View {
    @Environment(\.dismiss) private var dismiss
    let pem: String

    var body: some View {
        NavigationStack {
            List {
                if let details = PublicKeyDetails(pem: pem) {
                    LabeledContent("Algorithm", value: details.algorithm)
                    LabeledContent("Key size", value: "\(details.keySize) bits")
                    VStack(alignment: .leading, spacing: 8) {
                        Text("SHA-256 fingerprint")
                        Text(details.fingerprint)
                            .font(.footnote.monospaced())
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                } else {
                    Text("This public key could not be read or uses an unsupported format.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Public Key Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
