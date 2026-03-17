import SwiftUI

struct SystemInfoView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var info: PeblarSystemInformation?
    @State private var isLoading = false

    var body: some View {
        Group {
            if let info {
                List {
                    Section("Product") {
                        LabeledContent("Vendor", value: info.productVendorName)
                        LabeledContent("Model", value: info.productModelName)
                        LabeledContent("Part number", value: info.productNumber)
                        LabeledContent("Serial number", value: info.productSerialNumber)
                        LabeledContent("Customer ID", value: info.customerId)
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
                        LabeledContent("Fixed cable rating", value: "\(info.hardwareFixedCableRating) A")
                        LabeledContent("Phase support", value: info.hardwareOneOrThreePhase == 1 ? "Single phase" : "Three phase")
                        capabilityRow("Can change phases", info.canChangeChargingPhases)
                        capabilityRow("Can charge 1-phase", info.canChargeSinglePhase)
                        capabilityRow("Can charge 3-phase", info.canChargeThreePhases)
                    }
                }
            } else if isLoading {
                ProgressView("Loading system information…")
            } else {
                ContentUnavailableView(
                    "No Data",
                    systemImage: "info.circle",
                    description: Text("Pull to refresh or tap the refresh button.")
                )
            }
        }
        .navigationTitle("System Info")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await load() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task { await load() }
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
        info = try? await session.systemInformation()
        isLoading = false
    }
}
