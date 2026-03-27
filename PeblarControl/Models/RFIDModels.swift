import Foundation

public struct PeblarRfidToken: Codable, Identifiable {
    public var id: String { rfidTokenUid }
    public let rfidTokenUid: String
    public let rfidTokenDescription: String

    enum CodingKeys: String, CodingKey {
        case rfidTokenUid = "RfidTokenUid"
        case rfidTokenDescription = "RfidTokenDescription"
    }

    public init(rfidTokenUid: String, rfidTokenDescription: String) {
        self.rfidTokenUid = rfidTokenUid
        self.rfidTokenDescription = rfidTokenDescription
    }
}

public struct PeblarRfidTokenListResponse: Codable {
    public let tokens: [PeblarRfidToken]

    enum CodingKeys: String, CodingKey {
        case tokens = "Tokens"
    }
}
