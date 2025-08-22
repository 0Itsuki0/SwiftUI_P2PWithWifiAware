//
//  WIFIAwareDemoApp.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/21.
//

import SwiftUI
import WiFiAware

@main
struct WIFIAwareDemoApp: App {
    private let connectionManager = P2PConnectionManager()

    var body: some Scene {
        WindowGroup {
            if WACapabilities.supportedFeatures.contains(.wifiAware) {
                ContentView()
                    .environment(connectionManager)
            } else {
                ContentUnavailableView {
                    Label("Wi-Fi Aware Not Supported", systemImage: "exclamationmark.octagon")
                }
            }

        }
    }
}
