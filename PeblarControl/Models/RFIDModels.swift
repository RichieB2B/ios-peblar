import Foundation

struct PeblarRfidToken: Codable, Identifiable {
    var id: String { rfidTokenUid }
    let rfidTokenUid: String
    let rfidTokenDescription: String

    enum CodingKeys: String, CodingKey {
        case rfidTokenUid = "RfidTokenUid"
        case rfidTokenDescription = "RfidTokenDescription"
    }
}

struct PeblarRfidTokenListResponse: Codable {
    let tokens: [PeblarRfidToken]

    enum CodingKeys: String, CodingKey {
        case tokens = "Tokens"
    }
}
