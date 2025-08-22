//
//  PairedDeviceView.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/23.
//


import SwiftUI


struct PairedDeviceView: View {
    @Environment(P2PConnectionManager.self) private var connectionManager

    var body: some View {
        List {
            if connectionManager.pairedDevices.isEmpty {
                Text("No device paired")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else {
                ForEach(Array(connectionManager.pairedDevices.keys)) { device in
                    HStack(spacing: 16) {
                        Text(device.displayName)
                        Spacer()
                        
                        Text((connectionManager.pairedDevices[device] ?? false) ? "Connected" : "Not Connected")
                            .foregroundStyle(.secondary)
                        
                    }
                }
            }
        }
        .contentMargins(.top, 8)
        .navigationTitle("Paired Devices")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(content: {
            ToolbarItem(placement: .topBarTrailing, content: {
                AddPairedDeviceView(discoveryMode: connectionManager.mode, minimumStyle: true)
            })
        })
    }

}
