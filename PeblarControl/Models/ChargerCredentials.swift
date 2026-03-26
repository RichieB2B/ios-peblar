import Foundation

struct ChargerCredentials {
    let host: String
    let password: String
}

struct DiscoveredCharger: Identifiable {
    var id: String { hostname }
    let hostname: String
    let addresses: [String]
    let serialNumber: String
    let softwareVersion: String

    var primaryAddress: String {
        addresses.first ?? hostname
    }
}
