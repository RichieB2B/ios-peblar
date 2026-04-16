import Foundation

// MARK: - Versions

public struct PeblarVersions: Codable {
    let firmware: String?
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
    let activeErrorCodes: [String]
    let activeWarningCodes: [String]
    let cellularSignalStrength: Int?
    let firmwareVersion: String
    let forceSinglePhaseAllowed: Bool
    let phaseCount: Int
    let productPartNumber: String
    let productSerialNumber: String
    let uptime: Int
    let wlanSignalStrength: Int?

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
}
