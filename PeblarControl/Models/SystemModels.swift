import Foundation

// MARK: - Versions

public struct PeblarVersions: Codable {
    public let firmware: String?
    let customization: String?

    enum CodingKeys: String, CodingKey {
        case firmware = "Firmware"
        case customization = "Customization"
    }
}

// MARK: - System Information (GET /api/v1/system/info)

public struct PeblarSystemInformation: Codable {
    let canChangeChargingPhases: Bool
    let canChargeSinglePhase: Bool
    let canChargeThreePhases: Bool
    let customerId: String
    /// Omitted when not provisioned for customer-signed update packages.
    let customerUpdatePackagePubKey: String?
    let ethernetMacAddress: String
    let firmwareVersion: String
    let hostname: String
    /// Omitted on some firmware / hardware combinations.
    let hardwareFixedCableRating: Int?
    let hardwareFirmwareCompatibility: String
    let hardwareHasBop: Bool
    let hardwareHasBuzzer: Bool
    let hardwareHasEichrechtLaserMarking: Bool
    let hardwareHasEthernet: Bool
    let hardwareHasLed: Bool
    let hardwareHasLte: Bool
    let hardwareHasMeter: Bool
    let hardwareHasMeterDisplay: Bool
    let hardwareHasPlc: Bool
    let hardwareHasRfid: Bool
    let hardwareHasRs485: Bool
    let hardwareHasSocket: Bool
    let hardwareHasTpm: Bool
    let hardwareHasWlan: Bool
    let hardwareMaxCurrent: Int
    let hardwareOneOrThreePhase: Int
    let mainboardPartNumber: String
    let mainboardSerialNumber: String
    let meterFirmwareVersion: String
    let productModelName: String
    let productNumber: String
    let productSerialNumber: String
    let productVendorName: String
    let wlanApMacAddress: String
    let wlanMacAddress: String

    enum CodingKeys: String, CodingKey {
        case canChangeChargingPhases = "CanChangeChargingPhases"
        case canChargeSinglePhase = "CanChargeSinglePhase"
        case canChargeThreePhases = "CanChargeThreePhases"
        case customerId = "CustomerId"
        case customerUpdatePackagePubKey = "CustomerUpdatePackagePubKey"
        case ethernetMacAddress = "EthMacAddr"
        case firmwareVersion = "FwIdent"
        case hostname = "Hostname"
        case hardwareFixedCableRating = "HwFixedCableRating"
        case hardwareFirmwareCompatibility = "HwFwCompat"
        case hardwareHasBop = "HwHasBop"
        case hardwareHasBuzzer = "HwHasBuzzer"
        case hardwareHasEichrechtLaserMarking = "HwHasEichrechtLaserMarking"
        case hardwareHasEthernet = "HwHasEthernet"
        case hardwareHasLed = "HwHasLed"
        case hardwareHasLte = "HwHasLte"
        case hardwareHasMeter = "HwHasMeter"
        case hardwareHasMeterDisplay = "HwHasMeterDisplay"
        case hardwareHasPlc = "HwHasPlc"
        case hardwareHasRfid = "HwHasRfid"
        case hardwareHasRs485 = "HwHasRs485"
        case hardwareHasSocket = "HwHasSocket"
        case hardwareHasTpm = "HwHasTpm"
        case hardwareHasWlan = "HwHasWlan"
        case hardwareMaxCurrent = "HwMaxCurrent"
        case hardwareOneOrThreePhase = "HwOneOrThreePhase"
        case mainboardPartNumber = "MainboardPn"
        case mainboardSerialNumber = "MainboardSn"
        case meterFirmwareVersion = "MeterFwIdent"
        case productModelName = "ProductModelName"
        case productNumber = "ProductPn"
        case productSerialNumber = "ProductSn"
        case productVendorName = "ProductVendorName"
        case wlanApMacAddress = "WlanApMacAddr"
        case wlanMacAddress = "WlanStaMacAddr"
    }
}

// MARK: - System Status (GET /api/wlac/v1/system)

public struct PeblarSystem: Codable {
    let activeErrorCodes: [Int]
    let activeWarningCodes: [Int]
    let cellularSignalStrength: Int?
    let firmwareVersion: String
    let forceSinglePhaseAllowed: Bool
    let phaseCount: Int
    let productPartNumber: String
    let productSerialNumber: String
    let uptime: Int
    let wlanSignalStrength: Int?

    public var displayedActiveErrorCodes: [Int] {
        activeErrorCodes
    }

    public init(
        activeErrorCodes: [Int],
        activeWarningCodes: [Int],
        cellularSignalStrength: Int?,
        firmwareVersion: String,
        forceSinglePhaseAllowed: Bool,
        phaseCount: Int,
        productPartNumber: String,
        productSerialNumber: String,
        uptime: Int,
        wlanSignalStrength: Int?
    ) {
        self.activeErrorCodes = activeErrorCodes
        self.activeWarningCodes = activeWarningCodes
        self.cellularSignalStrength = cellularSignalStrength
        self.firmwareVersion = firmwareVersion
        self.forceSinglePhaseAllowed = forceSinglePhaseAllowed
        self.phaseCount = phaseCount
        self.productPartNumber = productPartNumber
        self.productSerialNumber = productSerialNumber
        self.uptime = uptime
        self.wlanSignalStrength = wlanSignalStrength
    }

    enum CodingKeys: String, CodingKey {
        case activeErrorCodes = "ActiveErrorCodes"
        case activeWarningCodes = "ActiveWarningCodes"
        case cellularSignalStrength = "CellularSignalStrength"
        case firmwareVersion = "FirmwareVersion"
        case forceSinglePhaseAllowed = "Force1PhaseAllowed"
        case phaseCount = "PhaseCount"
        case productPartNumber = "ProductPn"
        case productSerialNumber = "ProductSn"
        case uptime = "Uptime"
        case wlanSignalStrength = "WlanSignalStrength"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        activeErrorCodes = try container.decodeFlexibleIntArray(forKey: .activeErrorCodes)
        activeWarningCodes = try container.decodeFlexibleIntArray(forKey: .activeWarningCodes)
        cellularSignalStrength = try container.decodeIfPresent(Int.self, forKey: .cellularSignalStrength)
        firmwareVersion = try container.decode(String.self, forKey: .firmwareVersion)
        forceSinglePhaseAllowed = try container.decode(Bool.self, forKey: .forceSinglePhaseAllowed)
        phaseCount = try container.decode(Int.self, forKey: .phaseCount)
        productPartNumber = try container.decode(String.self, forKey: .productPartNumber)
        productSerialNumber = try container.decode(String.self, forKey: .productSerialNumber)
        uptime = try container.decode(Int.self, forKey: .uptime)
        wlanSignalStrength = try container.decodeIfPresent(Int.self, forKey: .wlanSignalStrength)
    }
}

private extension KeyedDecodingContainer {

    func decodeFlexibleIntArray(forKey key: Key) throws -> [Int] {
        if let ints = try? decodeIfPresent([Int].self, forKey: key) {
            return ints
        }
        if let strings = try? decodeIfPresent([String].self, forKey: key) {
            return strings.compactMap(Int.init)
        }
        return try decode([Int].self, forKey: key)
    }
}

// MARK: - System Status Warning Labels

public struct PeblarSystemStatusWarningLabels: Equatable {
    public static let empty = PeblarSystemStatusWarningLabels(labelsByCode: [:])

    public let labelsByCode: [Int: String]

    public init(labelsByCode: [Int: String]) {
        self.labelsByCode = labelsByCode
    }

    public func label(for code: Int) -> String? {
        labelsByCode[code]
    }
}

public enum PeblarSystemStatusWarningLabelParser {

    public static func scriptURLs(in html: String, baseURL: URL) -> [URL] {
        let pattern = #"<script\b[^>]*\bsrc\s*=\s*(['"])(.*?)\1"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return []
        }

        let range = NSRange(html.startIndex..<html.endIndex, in: html)
        var urls: [URL] = []
        var seen = Set<URL>()
        for match in regex.matches(in: html, range: range) {
            guard match.numberOfRanges >= 3,
                  let srcRange = Range(match.range(at: 2), in: html),
                  let url = URL(string: String(html[srcRange]), relativeTo: baseURL)?.absoluteURL,
                  !seen.contains(url) else {
                continue
            }
            seen.insert(url)
            urls.append(url)
        }
        return urls
    }

    public static func warningLabels(in javaScript: String) -> PeblarSystemStatusWarningLabels? {
        let maps = systemStatusObjects(in: javaScript).compactMap(extractLabels(from:))
        guard !maps.isEmpty else { return nil }
        return PeblarSystemStatusWarningLabels(labelsByCode: preferredEnglishMap(from: maps))
    }

    private static func systemStatusObjects(in javaScript: String) -> [Substring] {
        let marker = "system_status:"
        var objects: [Substring] = []
        var searchStart = javaScript.startIndex

        while let markerRange = javaScript.range(of: marker, range: searchStart..<javaScript.endIndex),
              let objectStart = javaScript[markerRange.upperBound...].firstIndex(of: "{") {
            guard let objectEnd = matchingBrace(in: javaScript, openingBrace: objectStart) else {
                break
            }
            objects.append(javaScript[objectStart...objectEnd])
            searchStart = javaScript.index(after: objectEnd)
        }

        return objects
    }

    private static func matchingBrace(in source: String, openingBrace: String.Index) -> String.Index? {
        var depth = 0
        var index = openingBrace
        var stringDelimiter: Character?
        var isEscaped = false

        while index < source.endIndex {
            let character = source[index]
            if let delimiter = stringDelimiter {
                if isEscaped {
                    isEscaped = false
                } else if character == "\\" {
                    isEscaped = true
                } else if character == delimiter {
                    stringDelimiter = nil
                }
            } else if character == "\"" || character == "'" || character == "`" {
                stringDelimiter = character
            } else if character == "{" {
                depth += 1
            } else if character == "}" {
                depth -= 1
                if depth == 0 {
                    return index
                }
            }
            index = source.index(after: index)
        }

        return nil
    }

    private static func extractLabels(from object: Substring) -> [Int: String]? {
        let pattern = #"([0-9]+(?:e[0-9]+)?)\s*:\s*e=>\{.*?return\s+t\(\[\s*"((?:\\.|[^"\\])*)"\s*\]\)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else {
            return nil
        }

        let text = String(object)
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        var labels: [Int: String] = [:]
        for match in regex.matches(in: text, range: range) {
            guard match.numberOfRanges >= 3,
                  let codeRange = Range(match.range(at: 1), in: text),
                  let labelRange = Range(match.range(at: 2), in: text),
                  let code = parseJavaScriptNumericLiteral(String(text[codeRange])),
                  let label = decodeJavaScriptStringContent(String(text[labelRange])) else {
                continue
            }
            labels[code] = label
        }

        return labels.isEmpty ? nil : labels
    }

    private static func preferredEnglishMap(from maps: [[Int: String]]) -> [Int: String] {
        maps.max { englishScore($0) < englishScore($1) } ?? maps[0]
    }

    private static func englishScore(_ labels: [Int: String]) -> Int {
        let anchors = [
            "Backoffice communication lost",
            "Offline OCPP message storage is full",
            "Commissioning not completed",
            "Thermal derating limit reached",
        ]
        return labels.values.reduce(0) { score, label in
            score + anchors.filter { label.contains($0) }.count
        }
    }

    private static func parseJavaScriptNumericLiteral(_ literal: String) -> Int? {
        if let value = Int(literal) {
            return value
        }
        guard let value = Double(literal), value.rounded() == value else {
            return nil
        }
        return Int(value)
    }

    private static func decodeJavaScriptStringContent(_ content: String) -> String? {
        let json = "\"\(content)\""
        return try? JSONDecoder().decode(String.self, from: Data(json.utf8))
    }
}
