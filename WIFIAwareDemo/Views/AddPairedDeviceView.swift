//
//  DeviceDiscoveryView.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/21.
//


import DeviceDiscoveryUI
import SwiftUI
import WiFiAware

// NOTE:
// Devices.userSpecifiedDevices will not show previously paired device.
// Using Devices.allPairedDevices will cause nothing (no devices) showing up.
// And there isn't a way to forget a previously paired device.

struct AddPairedDeviceView: View {
    let discoveryMode: DeviceDiscoveryMode
    let minimumStyle: Bool

    var body: some View {

        if discoveryMode == .publish {
            if let service = WAPublishableService.p2pService {
                
                let devices: WAPublisherListener.Devices = .userSpecifiedDevices

                let listenerProvider: ListenerProvider = .wifiAware(.connecting(to: service, from: devices, datapath: P2PConnectionManager.dataPath), active: nil)

                DevicePairingView(listenerProvider, access: .default, label: {
                    label
                }, fallback: {
                    fallback
                })
            
            } else {
                if !self.minimumStyle {
                    errorMessage("Error Getting `WAPublishableService`. \nPlease check project set up.")
                }
            }
            
        } else {
            
            if let service = WASubscribableService.p2pService {
                let devices: WASubscriberBrowser.Devices = .userSpecifiedDevices

                let browserProvider = WASubscriberBrowser.wifiAware(.connecting(to: devices, from: service), active: nil)
            
                DevicePicker(browserProvider, onSelect: { endpoint in
                    print("Paired Endpoint selected: \(endpoint)")
                }, label: {
                    label
                }, fallback: {
                    fallback
                }, parameters: {
                    let parameters = NWParameters.applicationService
                    parameters.serviceClass = P2PConnectionManager.serviceClass
                    parameters.wifiAware = P2PConnectionManager.performanceMode == .realtime ? .realtime : .defaults
                    return parameters
                })
                
            } else {
                if !self.minimumStyle {
                    errorMessage("Error Getting `WASubscribableService`. \nPlease check project set up.")
                }
            }
        }
    }
    
    var label: some View {
        Group {
            let text = Text("Add Devices")
                .font(.headline)
            
            if self.minimumStyle {
                text
                    .padding(.horizontal, 8)
            } else {
                text
                    .padding()
                    .glassEffect(.regular.interactive())
            }
        }
    }
    
    var fallback: some View {
        Group {
            if !self.minimumStyle {
                errorMessage("Device Pairing Not Supported")
            } else {
                HStack {
                    Image(systemName: "xmark.circle")
                        .foregroundStyle(.red)
                    errorMessage("Discovery")
                }
                .padding(.horizontal, 8)
            }
        }
    }
    
    private func errorMessage(_ message: String) -> some View {
        Text(message)
            .font(.headline)
            .foregroundStyle(.red)
            .multilineTextAlignment(.leading)

    }
}
