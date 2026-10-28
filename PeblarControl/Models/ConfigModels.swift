import Foundation

// MARK: - Smart Charging Mode

enum SmartChargingMode: String, CaseIterable, Identifiable, Sendable {
    case defaultMode = "default"
    case fastSolar = "fast_solar"
    case smartSolar = "smart_solar"
    case pureSolar = "pure_solar"
    case customSolar = "custom_solar"
    case scheduled = "scheduled"

    var id: String { rawValue }

    static func availableCases(firmware: String?) -> [Self] {
        guard let firmware, !firmware.isEmpty,
              firmware.compare("1.10", options: .numeric) == .orderedAscending else {
            return allCases
        }
        return allCases.filter { $0 != .customSolar }
    }

    var displayName: String {
        switch self {
        case .defaultMode: return "Default (no strategy)"
        case .fastSolar: return "Fast Solar (grid + solar)"
        case .smartSolar: return "Smart Solar (optimized mix)"
        case .pureSolar: return "Pure Solar only"
        case .customSolar: return "Custom Solar"
        case .scheduled: return "Scheduled charging"
        }
    }

    var systemImage: String {
        switch self {
        case .defaultMode: return "bolt.fill"
        case .fastSolar: return "bolt.and.sparkles"
        case .smartSolar: return "sun.and.horizon.fill"
        case .pureSolar: return "sun.max.fill"
        case .customSolar: return "slider.horizontal.3"
        case .scheduled: return "calendar.badge.clock"
        }
    }
}

enum SolarChargingMode: String, Codable {
    case maxSolar = "MaxSolar"
    case optimizedSolar = "OptimizedSolar"
    case pureSolar = "PureSolar"
    case customSolar = "CustomSolar"
}

enum LedIntensityMode: String, Codable {
    case auto = "Auto"
    case fixed = "Fixed"
}

// MARK: - User Configuration (GET /api/v1/config/user)

public struct PeblarUserConfiguration: Codable {
    /// Milliamperes from `BopFallbackCurrent`.
    let bopFallbackCurrent: Int
    let bopHomeWizardAddress: String
    let bopSource: String
    let connectedPhases: Int
    let currentControlBopEnabled: Bool
    let currentControlBopFuseRating: Int
    let currentControlFixedChargeCurrentLimit: Int
    let groundMonitoring: Bool
    let groupLoadBalancingEnabled: Bool
    let groupLoadBalancingFallbackCurrent: Int
    let groupLoadBalancingGroupId: Int
    let groupLoadBalancingInterface: String
    let groupLoadBalancingMaxCurrent: Int
    let groupLoadBalancingRole: String
    let buzzerVolume: Int
    let ledIntensityManual: Int
    let ledIntensityMax: Int
    let ledIntensityMin: Int
    let ledIntensityMode: LedIntensityMode
    let localRestApiAccessMode: AccessMode
    let localRestApiAllowed: Bool
    let localRestApiEnabled: Bool
    let localSmartChargingAllowed: Bool
    let modbusServerAccessMode: AccessMode
    let modbusServerAllowed: Bool
    let modbusServerEnabled: Bool
    let phaseRotation: String
    let powerLimitInputDi1Inverse: Bool
    let powerLimitInputDi1Limit: Int
    let powerLimitInputDi2Inverse: Bool
    let powerLimitInputDi2Limit: Int
    let powerLimitInputEnabled: Bool
    let predefinedCpoName: String
    let scheduledChargingAllowed: Bool
    let scheduledChargingEnabled: Bool
    let seccOcppActive: Bool
    let seccOcppUri: String
    let sessionManagerChargeWithoutAuth: Bool
    let solarChargingAllowed: Bool
    let solarChargingEnabled: Bool
    let solarChargingMode: SolarChargingMode
    let solarChargingSource: String
    /// `nil` when the key is absent (older firmware).
    let solarChargingCustomAlwaysCharge: Bool?
    /// `nil` when the key is absent (older firmware). Watts.
    let solarChargingCustomPowerTarget: Int?
    /// `nil` when the key is absent (older firmware). Watts.
    let solarChargingCustomPowerThreshold: Int?
    let timeZone: String
    let userDefinedChargeLimitCurrent: Int
    let userDefinedChargeLimitCurrentAllowed: Bool
    let userDefinedHouseholdPowerLimit: Int
    let userDefinedHouseholdPowerLimitAllowed: Bool
    let userDefinedHouseholdPowerLimitEnabled: Bool
    /// `nil` when absent; `"notselected"` / `"none"` mean no meter source (see `UserConfigView.householdPowerControlsVisible`).
    let userDefinedHouseholdPowerLimitSource: String?
    /// `nil` when the key is absent (older firmware).
    let userKeepSocketLocked: Bool?
    let vdePhaseImbalanceEnabled: Bool
    let vdePhaseImbalanceLimit: Int
    let webIfUpdateHelper: Bool

    enum CodingKeys: String, CodingKey {
        case bopFallbackCurrent = "BopFallbackCurrent"
        case bopHomeWizardAddress = "BopHomeWizardAddress"
        case bopSource = "BopSource"
        case connectedPhases = "ConnectedPhases"
        case currentControlBopEnabled = "CurrentCtrlBopEnable"
        case currentControlBopFuseRating = "CurrentCtrlBopFuseRating"
        case currentControlFixedChargeCurrentLimit = "CurrentCtrlFixedChargeCurrentLimit"
        case groundMonitoring = "GroundMonitoring"
        case groupLoadBalancingEnabled = "GroupLoadBalancingEnable"
        case groupLoadBalancingFallbackCurrent = "GroupLoadBalancingFallbackCurrent"
        case groupLoadBalancingGroupId = "GroupLoadBalancingGroupId"
        case groupLoadBalancingInterface = "GroupLoadBalancingInterface"
        case groupLoadBalancingMaxCurrent = "GroupLoadBalancingMaxCurrent"
        case groupLoadBalancingRole = "GroupLoadBalancingRole"
        case buzzerVolume = "HmiBuzzerVolume"
        case ledIntensityManual = "HmiLedIntensityManual"
        case ledIntensityMax = "HmiLedIntensityMax"
        case ledIntensityMin = "HmiLedIntensityMin"
        case ledIntensityMode = "HmiLedIntensityMode"
        case localRestApiAccessMode = "LocalRestApiAccessMode"
        case localRestApiAllowed = "LocalRestApiAllowed"
        case localRestApiEnabled = "LocalRestApiEnable"
        case localSmartChargingAllowed = "LocalSmartChargingAllowed"
        case modbusServerAccessMode = "ModbusServerAccessMode"
        case modbusServerAllowed = "ModbusServerAllowed"
        case modbusServerEnabled = "ModbusServerEnable"
        case phaseRotation = "PhaseRotation"
        case powerLimitInputDi1Inverse = "PowerLimitInputDi1Inverse"
        case powerLimitInputDi1Limit = "PowerLimitInputDi1Limit"
        case powerLimitInputDi2Inverse = "PowerLimitInputDi2Inverse"
        case powerLimitInputDi2Limit = "PowerLimitInputDi2Limit"
        case powerLimitInputEnabled = "PowerLimitInputEnable"
        case predefinedCpoName = "PredefinedCpoName"
        case scheduledChargingAllowed = "ScheduledChargingAllowed"
        case scheduledChargingEnabled = "ScheduledChargingEnable"
        case seccOcppActive = "SeccOcppActive"
        case seccOcppUri = "SeccOcppUri"
        case sessionManagerChargeWithoutAuth = "SessionManagerChargeWithoutAuth"
        case solarChargingAllowed = "SolarChargingAllowed"
        case solarChargingEnabled = "SolarChargingEnable"
        case solarChargingMode = "SolarChargingMode"
        case solarChargingSource = "SolarChargingSource"
        case solarChargingCustomAlwaysCharge = "SolarChargingCustomAlwaysCharge"
        case solarChargingCustomPowerTarget = "SolarChargingCustomPowerTarget"
        case solarChargingCustomPowerThreshold = "SolarChargingCustomPowerThreshold"
        case timeZone = "TimeZone"
        case userDefinedChargeLimitCurrent = "UserDefinedChargeLimitCurrent"
        case userDefinedChargeLimitCurrentAllowed = "UserDefinedChargeLimitCurrentAllowed"
        case userDefinedHouseholdPowerLimit = "UserDefinedHouseholdPowerLimit"
        case userDefinedHouseholdPowerLimitAllowed = "UserDefinedHouseholdPowerLimitAllowed"
        case userDefinedHouseholdPowerLimitEnabled = "UserDefinedHouseholdPowerLimitEnable"
        case userDefinedHouseholdPowerLimitSource = "UserDefinedHouseholdPowerLimitSource"
        case userKeepSocketLocked = "UserKeepSocketLocked"
        case vdePhaseImbalanceEnabled = "VDEPhaseImbalanceEnable"
        case vdePhaseImbalanceLimit = "VDEPhaseImbalanceLimit"
        case webIfUpdateHelper = "WebIfUpdateHelper"
    }

    /// Derives the active smart charging mode from stored flags
    var smartChargingMode: SmartChargingMode {
        if scheduledChargingEnabled && !solarChargingEnabled { return .scheduled }
        if !solarChargingEnabled { return .defaultMode }
        switch solarChargingMode {
        case .maxSolar: return .fastSolar
        case .optimizedSolar: return .smartSolar
        case .pureSolar: return .pureSolar
        case .customSolar: return .customSolar
        }
    }
}

public extension PeblarUserConfiguration {
    /// Copy with an updated `UserKeepSocketLocked` value (e.g. demo mode after a toggle).
    func withUserKeepSocketLocked(_ locked: Bool) -> PeblarUserConfiguration {
        PeblarUserConfiguration(
            bopFallbackCurrent: bopFallbackCurrent,
            bopHomeWizardAddress: bopHomeWizardAddress,
            bopSource: bopSource,
            connectedPhases: connectedPhases,
            currentControlBopEnabled: currentControlBopEnabled,
            currentControlBopFuseRating: currentControlBopFuseRating,
            currentControlFixedChargeCurrentLimit: currentControlFixedChargeCurrentLimit,
            groundMonitoring: groundMonitoring,
            groupLoadBalancingEnabled: groupLoadBalancingEnabled,
            groupLoadBalancingFallbackCurrent: groupLoadBalancingFallbackCurrent,
            groupLoadBalancingGroupId: groupLoadBalancingGroupId,
            groupLoadBalancingInterface: groupLoadBalancingInterface,
            groupLoadBalancingMaxCurrent: groupLoadBalancingMaxCurrent,
            groupLoadBalancingRole: groupLoadBalancingRole,
            buzzerVolume: buzzerVolume,
            ledIntensityManual: ledIntensityManual,
            ledIntensityMax: ledIntensityMax,
            ledIntensityMin: ledIntensityMin,
            ledIntensityMode: ledIntensityMode,
            localRestApiAccessMode: localRestApiAccessMode,
            localRestApiAllowed: localRestApiAllowed,
            localRestApiEnabled: localRestApiEnabled,
            localSmartChargingAllowed: localSmartChargingAllowed,
            modbusServerAccessMode: modbusServerAccessMode,
            modbusServerAllowed: modbusServerAllowed,
            modbusServerEnabled: modbusServerEnabled,
            phaseRotation: phaseRotation,
            powerLimitInputDi1Inverse: powerLimitInputDi1Inverse,
            powerLimitInputDi1Limit: powerLimitInputDi1Limit,
            powerLimitInputDi2Inverse: powerLimitInputDi2Inverse,
            powerLimitInputDi2Limit: powerLimitInputDi2Limit,
            powerLimitInputEnabled: powerLimitInputEnabled,
            predefinedCpoName: predefinedCpoName,
            scheduledChargingAllowed: scheduledChargingAllowed,
            scheduledChargingEnabled: scheduledChargingEnabled,
            seccOcppActive: seccOcppActive,
            seccOcppUri: seccOcppUri,
            sessionManagerChargeWithoutAuth: sessionManagerChargeWithoutAuth,
            solarChargingAllowed: solarChargingAllowed,
            solarChargingEnabled: solarChargingEnabled,
            solarChargingMode: solarChargingMode,
            solarChargingSource: solarChargingSource,
            solarChargingCustomAlwaysCharge: solarChargingCustomAlwaysCharge,
            solarChargingCustomPowerTarget: solarChargingCustomPowerTarget,
            solarChargingCustomPowerThreshold: solarChargingCustomPowerThreshold,
            timeZone: timeZone,
            userDefinedChargeLimitCurrent: userDefinedChargeLimitCurrent,
            userDefinedChargeLimitCurrentAllowed: userDefinedChargeLimitCurrentAllowed,
            userDefinedHouseholdPowerLimit: userDefinedHouseholdPowerLimit,
            userDefinedHouseholdPowerLimitAllowed: userDefinedHouseholdPowerLimitAllowed,
            userDefinedHouseholdPowerLimitEnabled: userDefinedHouseholdPowerLimitEnabled,
            userDefinedHouseholdPowerLimitSource: userDefinedHouseholdPowerLimitSource,
            userKeepSocketLocked: locked,
            vdePhaseImbalanceEnabled: vdePhaseImbalanceEnabled,
            vdePhaseImbalanceLimit: vdePhaseImbalanceLimit,
            webIfUpdateHelper: webIfUpdateHelper
        )
    }

    /// Copy with updated household import limit and/or enable flag (e.g. after a PATCH in the app).
    func replacingHouseholdPower(limit: Int? = nil, limitEnabled: Bool? = nil) -> PeblarUserConfiguration {
        PeblarUserConfiguration(
            bopFallbackCurrent: bopFallbackCurrent,
            bopHomeWizardAddress: bopHomeWizardAddress,
            bopSource: bopSource,
            connectedPhases: connectedPhases,
            currentControlBopEnabled: currentControlBopEnabled,
            currentControlBopFuseRating: currentControlBopFuseRating,
            currentControlFixedChargeCurrentLimit: currentControlFixedChargeCurrentLimit,
            groundMonitoring: groundMonitoring,
            groupLoadBalancingEnabled: groupLoadBalancingEnabled,
            groupLoadBalancingFallbackCurrent: groupLoadBalancingFallbackCurrent,
            groupLoadBalancingGroupId: groupLoadBalancingGroupId,
            groupLoadBalancingInterface: groupLoadBalancingInterface,
            groupLoadBalancingMaxCurrent: groupLoadBalancingMaxCurrent,
            groupLoadBalancingRole: groupLoadBalancingRole,
            buzzerVolume: buzzerVolume,
            ledIntensityManual: ledIntensityManual,
            ledIntensityMax: ledIntensityMax,
            ledIntensityMin: ledIntensityMin,
            ledIntensityMode: ledIntensityMode,
            localRestApiAccessMode: localRestApiAccessMode,
            localRestApiAllowed: localRestApiAllowed,
            localRestApiEnabled: localRestApiEnabled,
            localSmartChargingAllowed: localSmartChargingAllowed,
            modbusServerAccessMode: modbusServerAccessMode,
            modbusServerAllowed: modbusServerAllowed,
            modbusServerEnabled: modbusServerEnabled,
            phaseRotation: phaseRotation,
            powerLimitInputDi1Inverse: powerLimitInputDi1Inverse,
            powerLimitInputDi1Limit: powerLimitInputDi1Limit,
            powerLimitInputDi2Inverse: powerLimitInputDi2Inverse,
            powerLimitInputDi2Limit: powerLimitInputDi2Limit,
            powerLimitInputEnabled: powerLimitInputEnabled,
            predefinedCpoName: predefinedCpoName,
            scheduledChargingAllowed: scheduledChargingAllowed,
            scheduledChargingEnabled: scheduledChargingEnabled,
            seccOcppActive: seccOcppActive,
            seccOcppUri: seccOcppUri,
            sessionManagerChargeWithoutAuth: sessionManagerChargeWithoutAuth,
            solarChargingAllowed: solarChargingAllowed,
            solarChargingEnabled: solarChargingEnabled,
            solarChargingMode: solarChargingMode,
            solarChargingSource: solarChargingSource,
            solarChargingCustomAlwaysCharge: solarChargingCustomAlwaysCharge,
            solarChargingCustomPowerTarget: solarChargingCustomPowerTarget,
            solarChargingCustomPowerThreshold: solarChargingCustomPowerThreshold,
            timeZone: timeZone,
            userDefinedChargeLimitCurrent: userDefinedChargeLimitCurrent,
            userDefinedChargeLimitCurrentAllowed: userDefinedChargeLimitCurrentAllowed,
            userDefinedHouseholdPowerLimit: limit ?? userDefinedHouseholdPowerLimit,
            userDefinedHouseholdPowerLimitAllowed: userDefinedHouseholdPowerLimitAllowed,
            userDefinedHouseholdPowerLimitEnabled: limitEnabled ?? userDefinedHouseholdPowerLimitEnabled,
            userDefinedHouseholdPowerLimitSource: userDefinedHouseholdPowerLimitSource,
            userKeepSocketLocked: userKeepSocketLocked,
            vdePhaseImbalanceEnabled: vdePhaseImbalanceEnabled,
            vdePhaseImbalanceLimit: vdePhaseImbalanceLimit,
            webIfUpdateHelper: webIfUpdateHelper
        )
    }

    /// Copy with updated Custom Solar options (e.g. after a PATCH in the app, or in demo mode).
    func replacingSolarChargingCustom(alwaysCharge: Bool, powerTarget: Int, powerThreshold: Int) -> PeblarUserConfiguration {
        PeblarUserConfiguration(
            bopFallbackCurrent: bopFallbackCurrent,
            bopHomeWizardAddress: bopHomeWizardAddress,
            bopSource: bopSource,
            connectedPhases: connectedPhases,
            currentControlBopEnabled: currentControlBopEnabled,
            currentControlBopFuseRating: currentControlBopFuseRating,
            currentControlFixedChargeCurrentLimit: currentControlFixedChargeCurrentLimit,
            groundMonitoring: groundMonitoring,
            groupLoadBalancingEnabled: groupLoadBalancingEnabled,
            groupLoadBalancingFallbackCurrent: groupLoadBalancingFallbackCurrent,
            groupLoadBalancingGroupId: groupLoadBalancingGroupId,
            groupLoadBalancingInterface: groupLoadBalancingInterface,
            groupLoadBalancingMaxCurrent: groupLoadBalancingMaxCurrent,
            groupLoadBalancingRole: groupLoadBalancingRole,
            buzzerVolume: buzzerVolume,
            ledIntensityManual: ledIntensityManual,
            ledIntensityMax: ledIntensityMax,
            ledIntensityMin: ledIntensityMin,
            ledIntensityMode: ledIntensityMode,
            localRestApiAccessMode: localRestApiAccessMode,
            localRestApiAllowed: localRestApiAllowed,
            localRestApiEnabled: localRestApiEnabled,
            localSmartChargingAllowed: localSmartChargingAllowed,
            modbusServerAccessMode: modbusServerAccessMode,
            modbusServerAllowed: modbusServerAllowed,
            modbusServerEnabled: modbusServerEnabled,
            phaseRotation: phaseRotation,
            powerLimitInputDi1Inverse: powerLimitInputDi1Inverse,
            powerLimitInputDi1Limit: powerLimitInputDi1Limit,
            powerLimitInputDi2Inverse: powerLimitInputDi2Inverse,
            powerLimitInputDi2Limit: powerLimitInputDi2Limit,
            powerLimitInputEnabled: powerLimitInputEnabled,
            predefinedCpoName: predefinedCpoName,
            scheduledChargingAllowed: scheduledChargingAllowed,
            scheduledChargingEnabled: scheduledChargingEnabled,
            seccOcppActive: seccOcppActive,
            seccOcppUri: seccOcppUri,
            sessionManagerChargeWithoutAuth: sessionManagerChargeWithoutAuth,
            solarChargingAllowed: solarChargingAllowed,
            solarChargingEnabled: solarChargingEnabled,
            solarChargingMode: solarChargingMode,
            solarChargingSource: solarChargingSource,
            solarChargingCustomAlwaysCharge: alwaysCharge,
            solarChargingCustomPowerTarget: powerTarget,
            solarChargingCustomPowerThreshold: powerThreshold,
            timeZone: timeZone,
            userDefinedChargeLimitCurrent: userDefinedChargeLimitCurrent,
            userDefinedChargeLimitCurrentAllowed: userDefinedChargeLimitCurrentAllowed,
            userDefinedHouseholdPowerLimit: userDefinedHouseholdPowerLimit,
            userDefinedHouseholdPowerLimitAllowed: userDefinedHouseholdPowerLimitAllowed,
            userDefinedHouseholdPowerLimitEnabled: userDefinedHouseholdPowerLimitEnabled,
            userDefinedHouseholdPowerLimitSource: userDefinedHouseholdPowerLimitSource,
            userKeepSocketLocked: userKeepSocketLocked,
            vdePhaseImbalanceEnabled: vdePhaseImbalanceEnabled,
            vdePhaseImbalanceLimit: vdePhaseImbalanceLimit,
            webIfUpdateHelper: webIfUpdateHelper
        )
    }
}

// MARK: - User Configuration Patch

struct PeblarSetChargeLimitRequest: Encodable {
    let userDefinedChargeLimitCurrent: Int

    enum CodingKeys: String, CodingKey {
        case userDefinedChargeLimitCurrent = "UserDefinedChargeLimitCurrent"
    }
}

public struct PeblarHouseholdPowerLimitRequest: Encodable {
    public let userDefinedHouseholdPowerLimit: Int

    public init(userDefinedHouseholdPowerLimit: Int) {
        self.userDefinedHouseholdPowerLimit = userDefinedHouseholdPowerLimit
    }

    enum CodingKeys: String, CodingKey {
        case userDefinedHouseholdPowerLimit = "UserDefinedHouseholdPowerLimit"
    }
}

public struct PeblarHouseholdPowerLimitEnableRequest: Encodable {
    public let userDefinedHouseholdPowerLimitEnabled: Bool

    public init(userDefinedHouseholdPowerLimitEnabled: Bool) {
        self.userDefinedHouseholdPowerLimitEnabled = userDefinedHouseholdPowerLimitEnabled
    }

    enum CodingKeys: String, CodingKey {
        case userDefinedHouseholdPowerLimitEnabled = "UserDefinedHouseholdPowerLimitEnable"
    }
}

public struct PeblarUserKeepSocketLockedRequest: Encodable {
    public let userKeepSocketLocked: Bool

    public init(userKeepSocketLocked: Bool) {
        self.userKeepSocketLocked = userKeepSocketLocked
    }

    enum CodingKeys: String, CodingKey {
        case userKeepSocketLocked = "UserKeepSocketLocked"
    }
}

struct PeblarSmartChargingRequest: Encodable {
    let solarChargingEnable: Bool?
    let solarChargingMode: SolarChargingMode?
    let scheduledChargingEnable: Bool?

    enum CodingKeys: String, CodingKey {
        case solarChargingEnable = "SolarChargingEnable"
        case solarChargingMode = "SolarChargingMode"
        case scheduledChargingEnable = "ScheduledChargingEnable"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if let solarChargingEnable { try container.encode(solarChargingEnable, forKey: .solarChargingEnable) }
        if let solarChargingMode { try container.encode(solarChargingMode, forKey: .solarChargingMode) }
        if let scheduledChargingEnable { try container.encode(scheduledChargingEnable, forKey: .scheduledChargingEnable) }
    }

    init(mode: SmartChargingMode) {
        switch mode {
        case .defaultMode:
            solarChargingEnable = false; solarChargingMode = nil; scheduledChargingEnable = false
        case .scheduled:
            solarChargingEnable = false; solarChargingMode = nil; scheduledChargingEnable = true
        case .fastSolar:
            solarChargingEnable = true; solarChargingMode = .maxSolar; scheduledChargingEnable = false
        case .smartSolar:
            solarChargingEnable = true; solarChargingMode = .optimizedSolar; scheduledChargingEnable = false
        case .pureSolar:
            solarChargingEnable = true; solarChargingMode = .pureSolar; scheduledChargingEnable = false
        case .customSolar:
            solarChargingEnable = true; solarChargingMode = .customSolar; scheduledChargingEnable = false
        }
    }
}

/// PATCH body for the Custom Solar charging options.
struct PeblarSolarChargingCustomRequest: Encodable {
    let solarChargingCustomAlwaysCharge: Bool
    let solarChargingCustomPowerTarget: Int
    let solarChargingCustomPowerThreshold: Int

    enum CodingKeys: String, CodingKey {
        case solarChargingCustomAlwaysCharge = "SolarChargingCustomAlwaysCharge"
        case solarChargingCustomPowerTarget = "SolarChargingCustomPowerTarget"
        case solarChargingCustomPowerThreshold = "SolarChargingCustomPowerThreshold"
    }
}

// MARK: - REST/Modbus API Control

struct PeblarRestApiAccessRequest: Encodable {
    let localRestApiEnabled: Bool?
    let localRestApiAccessMode: AccessMode?

    enum CodingKeys: String, CodingKey {
        case localRestApiEnabled = "LocalRestApiEnable"
        case localRestApiAccessMode = "LocalRestApiAccessMode"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if let localRestApiEnabled { try container.encode(localRestApiEnabled, forKey: .localRestApiEnabled) }
        if let localRestApiAccessMode { try container.encode(localRestApiAccessMode, forKey: .localRestApiAccessMode) }
    }
}

struct PeblarModbusAccessRequest: Encodable {
    let modbusServerEnabled: Bool?
    let modbusServerAccessMode: AccessMode?

    enum CodingKeys: String, CodingKey {
        case modbusServerEnabled = "ModbusServerEnable"
        case modbusServerAccessMode = "ModbusServerAccessMode"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if let modbusServerEnabled { try container.encode(modbusServerEnabled, forKey: .modbusServerEnabled) }
        if let modbusServerAccessMode { try container.encode(modbusServerAccessMode, forKey: .modbusServerAccessMode) }
    }
}

// MARK: - Network Configuration (GET /api/v1/config/network)

public struct PeblarNetworkConfiguration: Codable {
    let netMAlternativeDnsServerAddr: String
    let netMApEnable: Bool
    let netMDnsAuto: Bool
    let netMEthDhcpEnable: Bool
    let netMEthEnable: Bool
    let netMEthGatewayAddr: String
    let netMEthIpv4Addr: String
    let netMEthIpv4Netmask: String
    let netMIpv6Disable: Bool?
    let netMLteApn: String
    let netMLteApnAuth: String
    let netMLteApnIp: String
    let netMLteApnPass: String
    let netMLteApnUser: String
    let netMLteEnable: Bool
    let netMLteNbIotEnable: Bool
    let netMLteSimPin: String
    let netMPreferredDnsServerAddr: String
    let netMSsid: String
    let netMWlanDhcpEnable: Bool
    let netMWlanEnable: Bool
    let netMWlanIpv4Addr: String
    let netMWlanIpv4Netmask: String
    let ntpServer1: String
    let ntpServer2: String
    let ocppBasicAuthPassword: String?

    enum CodingKeys: String, CodingKey {
        case netMAlternativeDnsServerAddr = "NetMAlternativeDnsServerAddr"
        case netMApEnable = "NetMApEnable"
        case netMDnsAuto = "NetMDnsAuto"
        case netMEthDhcpEnable = "NetMEthDhcpEnable"
        case netMEthEnable = "NetMEthEnable"
        case netMEthGatewayAddr = "NetMEthGatewayAddr"
        case netMEthIpv4Addr = "NetMEthIpv4Addr"
        case netMEthIpv4Netmask = "NetMEthIpv4Netmask"
        case netMIpv6Disable = "NetMIpv6Disable"
        case netMLteApn = "NetMLteApn"
        case netMLteApnAuth = "NetMLteApnAuth"
        case netMLteApnIp = "NetMLteApnIp"
        case netMLteApnPass = "NetMLteApnPass"
        case netMLteApnUser = "NetMLteApnUser"
        case netMLteEnable = "NetMLteEnable"
        case netMLteNbIotEnable = "NetMLteNbIotEnable"
        case netMLteSimPin = "NetMLteSimPin"
        case netMPreferredDnsServerAddr = "NetMPreferredDnsServerAddr"
        case netMSsid = "NetMSsid"
        case netMWlanDhcpEnable = "NetMWlanDhcpEnable"
        case netMWlanEnable = "NetMWlanEnable"
        case netMWlanIpv4Addr = "NetMWlanIpv4Addr"
        case netMWlanIpv4Netmask = "NetMWlanIpv4Netmask"
        case ntpServer1 = "NtpServer1"
        case ntpServer2 = "NtpServer2"
        case ocppBasicAuthPassword = "OcppBasicAuthPassword"
    }
}

// MARK: - Network status (WebSocket /api/v1/ws, topic /network/status)

public struct NetworkStatusEvent: Codable {
    let topic: String
    let type: String
    let data: NetworkStatusEventData
}

public struct NetworkStatusEventData: Codable {
    let interface: String
    let netDns: NetworkStatusNetDns?
    let netProperties: NetworkStatusNetProperties?
    let signalStrength: Int
    let status: String
}

struct NetworkStatusNetDns: Codable {
    let alternativeDnsServer: String
    let preferredDnsServer: String
}

struct NetworkStatusNetProperties: Codable {
    let gateway: String
    let ipv4Addr: String
    let ipv4Netmask: String
}

enum PeblarNetworkStatusInterface: String {
    case ethernet = "EEthernet"
    case wlanSta = "EWlanSta"
    case wlanAp = "EWlanAp"
    case lte = "ELte"
}

// MARK: - Firmware update status (WebSocket /api/v1/ws, topic /system/fwupdate/status)

public struct FirmwareUpdateStatusEvent: Decodable {
    public let topic: String
    public let type: String
    public let data: FirmwareUpdateStatusData
}

public struct FirmwareUpdateStatusData: Decodable {
    public let status: String
}

/// Maps a raw fwupdate status string to the corresponding localized string key.
/// Derived from `Docs/ws/fwupdate-status-error.map` and the runtime mapping in the
/// web UI's `FwUploadErrorNotification` component.
public enum FirmwareUpdateStatus {
    case success
    case downloadFailed
    case notIdle
    case swUpdate
    case internalError

    public init(rawValue: String) {
        switch rawValue {
        case "EFwUpdateSuccess":           self = .success
        case "EFwUpdateErrDownloadFailed": self = .downloadFailed
        case "EFwUpdateErrNotIdle":        self = .notIdle
        case "EFwUpdateErrSWUpdate":       self = .swUpdate
        default:                           self = .internalError
        }
    }

    /// Whether this status indicates the update completed (successfully or not).
    public var isTerminal: Bool {
        switch self {
        case .success, .downloadFailed, .notIdle, .swUpdate, .internalError:
            return true
        }
    }
}

// MARK: - API Token

public struct PeblarApiToken: Codable {
    public let apiToken: String

    enum CodingKeys: String, CodingKey {
        case apiToken = "ApiToken"
    }
}
