//
//  EndpointView.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/23.
//

import SwiftUI
import WiFiAware

struct EndpointView: View {
    var endpoint: WAEndpoint

    @Environment(P2PConnectionManager.self) private var connectionManager

    @State private var connecting = false
    
    var body: some View {
        let deviceName = endpoint.device.displayName

        HStack {
            Text(deviceName)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer()
            
            Button(action: {
                connecting = true
                Task {
                    do {
                        try await connectionManager.makeConnection(to: endpoint)
                    } catch(let error) {
                        connectionManager.error = error
                    }
                    connecting = false
                }
            }, label: {
                Image(systemName: "link")
            })
            .contentShape(Rectangle())
            .buttonStyle(.borderless)
            .disabled(connecting)
        }
        .onAppear {
            self.connecting = false
        }
        .onDisappear {
            self.connecting = false
        }

    }
}
