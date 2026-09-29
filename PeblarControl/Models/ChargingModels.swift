import Foundation

// MARK: - EV Interface (GET/PATCH /api/wlac/v1/evinterface)

public enum CPState: String, Codable {
    case noEVConnected = "State A"
    case chargingSuspended = "State B"
    case charging = "State C"
    case chargingVentilation = "State D"
    case error = "State E"
    case fault = "State F"
    case invalid = "Invalid"
    case unknown = "Unknown"

    var displayName: String {
        switch self {
        case .noEVConnected: return "EV not connected"
        case .chargingSuspended: return "Charging suspended"
        case .charging: return "Charging"
        case .chargingVentilation: return "Charging (ventilation requested)"
        case .error: return "Error — short or powered off"
        case .fault: return "Fault — charger not operational"
        case .invalid: return "Invalid"
        case .unknown: return "Unknown"
        }
    }
}

enum ChargeLimiter: String, Codable {
    case chargingCable = "Charging cable"
    case currentLimiter = "Current limiter"
    case dynamicLoadBalancing = "Dynamic load balancing"
    case externalPowerLimit = "External power limit"
    case groupLoadBalancing = "Group load balancing"
    case hardwareLimitation = "Hardware limitation"
    case highTemperature = "High temperature"
    case householdPowerLimit = "Household power limit"
    case installationLimit = "Installation limit"
    case internalPowerLimit = "Internal power limit"
    case localModbusApi = "Local Modbus API"
    case localRestApi = "Local REST API"
    case localScheduledCharging = "Local scheduled charging"
    case ocppSmartCharging = "OCPP smart charging"
    case overcurrentProtection = "Overcurrent protection"
    case phaseImbalance = "Phase imbalance"
    case powerFactor = "Power factor"
    case solarCharging = "Solar charging"
}

public struct PeblarEVInterface: Codable {
    /// In mA — divide by 1000 for display in A
    let chargeCurrentLimit: Int
    /// In mA
    let chargeCurrentLimitActual: Int
    let chargeCurrentLimitSource: ChargeLimiter
    let cpState: CPState
    let forceSinglePhase: Bool
    /// Cable lock when reported by the charger; omitted on older firmware.
    let lockState: Bool?

    enum CodingKeys: String, CodingKey {
        case chargeCurrentLimit = "ChargeCurrentLimit"
        case chargeCurrentLimitActual = "ChargeCurrentLimitActual"
        case chargeCurrentLimitSource = "ChargeCurrentLimitSource"
        case cpState = "CpState"
        case forceSinglePhase = "Force1Phase"
        case lockState = "LockState"
    }
}

extension PeblarEVInterface {
    /// Localized-style label when `lockState` is present.
    public var lockStateDisplay: String? {
        lockState.map { $0 ? "Locked" : "Unlocked" }
    }
}

public struct PeblarEVInterfaceChange: Encodable {
    /// In mA
    let chargeCurrentLimit: Int?
    let forceSinglePhase: Bool?

    enum CodingKeys: String, CodingKey {
        case chargeCurrentLimit = "ChargeCurrentLimit"
        case forceSinglePhase = "Force1Phase"
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if let chargeCurrentLimit { try container.encode(chargeCurrentLimit, forKey: .chargeCurrentLimit) }
        if let forceSinglePhase { try container.encode(forceSinglePhase, forKey: .forceSinglePhase) }
    }

    public init(chargeCurrentLimit: Int?, forceSinglePhase: Bool?) {
        self.chargeCurrentLimit = chargeCurrentLimit
        self.forceSinglePhase = forceSinglePhase
    }
}

// MARK: - Connector (GET /api/v1/system/connector or /api/v1/connector/plug-state)

public struct PeblarConnector: Codable {
    /// Present on firmware 1.10 and later.
    let connectorId: String?
    let pluggedInEV: Bool
    let pluggedInEVSE: Bool

    enum CodingKeys: String, CodingKey {
        case connectorId = "ConnectorId"
        case pluggedInEV = "PluggedInEV"
        case pluggedInEVSE = "PluggedInEVSE"
    }
}

// MARK: - Health (GET /api/wlac/v1/health)

enum AccessMode: String, Codable {
    case readWrite = "ReadWrite"
    case readOnly = "ReadOnly"
}

public struct PeblarHealth: Codable {
    let accessMode: AccessMode
    let apiVersion: String

    enum CodingKeys: String, CodingKey {
        case accessMode = "AccessMode"
        case apiVersion = "ApiVersion"
    }
}

// MARK: - Meter (GET /api/wlac/v1/meter)

public struct PeblarMeter: Codable {
    /// In mA
    let currentPhase1: Int
    let currentPhase2: Int
    let currentPhase3: Int
    /// In Wh
    let energySession: Int
    let energyTotal: Int
    /// In W
    let powerPhase1: Int
    let powerPhase2: Int
    let powerPhase3: Int
    let powerTotal: Int
    /// In V (optional)
    let voltagePhase1: Int?
    let voltagePhase2: Int?
    let voltagePhase3: Int?

    enum CodingKeys: String, CodingKey {
        case currentPhase1 = "CurrentPhase1"
        case currentPhase2 = "CurrentPhase2"
        case currentPhase3 = "CurrentPhase3"
        case energySession = "EnergySession"
        case energyTotal = "EnergyTotal"
        case powerPhase1 = "PowerPhase1"
        case powerPhase2 = "PowerPhase2"
        case powerPhase3 = "PowerPhase3"
        case powerTotal = "PowerTotal"
        case voltagePhase1 = "VoltagePhase1"
        case voltagePhase2 = "VoltagePhase2"
        case voltagePhase3 = "VoltagePhase3"
    }

    var totalCurrentAmps: Double {
        Double(currentPhase1 + currentPhase2 + currentPhase3) / 1000.0
    }

    var energySessionKWh: Double { Double(energySession) / 1000.0 }
    var energyTotalKWh: Double { Double(energyTotal) / 1000.0 }
}

// MARK: - Connector status (WebSocket /api/v1/ws, topic /session/status/connector/1)

/// Top-level WebSocket message for the `/session/status/connector/1` topic.
public struct ConnectorStatusEvent: Decodable {
    public let topic: String
    public let type: String
    public let data: ConnectorStatusEventData
}

public struct ConnectorStatusEventData: Decodable {
    public let meterData: ConnectorStatusMeterData?
    public let state: String

    enum CodingKeys: String, CodingKey {
        case meterData
        case state
    }
}

/// Real-time meter readings from the connector WebSocket event.
public struct ConnectorStatusMeterData: Decodable {
    /// Per-phase instantaneous power in W; index 0 = L1, 1 = L2, 2 = L3.
    public let instantaneousPower: [Int]
    /// Session energy in Wh.
    public let sessionEnergy: Int
    /// Lifetime total energy in Wh.
    public let totalEnergy: Int

    enum CodingKeys: String, CodingKey {
        case instantaneousPower
        case sessionEnergy
        case totalEnergy
    }
}

// MARK: - Meter History (GET /api/v1/statistics/meterhistory)

public struct PeblarMeterHistory: Codable {
    let sessions: [PeblarMeterSession]
    let corrupted: Bool?
    let corruptedSession: [Bool]?

    enum CodingKeys: String, CodingKey {
        case sessions = "Session"
        case corrupted = "Corrupted"
        case corruptedSession = "CorruptedSession"
    }

    public init(sessions: [PeblarMeterSession], corrupted: Bool?, corruptedSession: [Bool]?) {
        self.sessions = sessions
        self.corrupted = corrupted
        self.corruptedSession = corruptedSession
    }
}

public struct PeblarMeterSession: Codable, Identifiable {
    /// Unix timestamp (seconds).
    let sessionStartTime: Int?
    /// Unix timestamp (seconds), missing for active session.
    let sessionEndTime: Int?
    /// RFID/Auth token used for the session when available.
    let authToken: String?
    let checksum: UInt32?
    let sessionNumber: Int?
    let sessionStartEnergymWh: Int?
    let sessionEndEnergymWh: Int?

    enum CodingKeys: String, CodingKey {
        case sessionStartTime = "SessionStartTime"
        case sessionEndTime = "SessionEndTime"
        case authToken = "AuthToken"
        case checksum = "Checksum"
        case sessionNumber = "SessionNumber"
        case sessionStartEnergymWh = "SessionStartEnergymWh"
        case sessionEndEnergymWh = "SessionEndEnergymWh"
    }

    public var id: String {
        let base = [
            sessionStartTime.map(String.init) ?? "",
            sessionEndTime.map(String.init) ?? "",
            authToken ?? "",
            sessionNumber.map(String.init) ?? "",
        ].joined(separator: "|")
        if base == "|||" {
            return "corrupt-\(checksum.map(String.init) ?? UUID().uuidString)"
        }
        return base
    }
}
