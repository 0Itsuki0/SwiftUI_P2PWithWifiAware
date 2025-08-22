//
//  WifiAware.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/23.
//

import SwiftUI
import WiFiAware
import Network

extension WAPublishableService {
    public static var p2pService: WAPublishableService? {
        self.allServices[P2PConnectionManager.serviceName]
    }
}

extension WASubscribableService {
    public static var p2pService: WASubscribableService? {
        self.allServices[P2PConnectionManager.serviceName]
    }
}

extension WAPairedDevice {
    var displayName: String {
        return self.name ?? self.pairingInfo?.pairingName ?? "(Unknown Device)"
    }
}


extension WAEndpoint{
    var connection: _NetworkConnection {
        let connection = NetworkConnection(
            to: self,
            using: .parameters {
                Coder(receiving: NetworkEvent.self, sending: NetworkEvent.self, using: NetworkJSONCoder()) {
                    UDP()
                }
            }
                .wifiAware { $0.performanceMode = P2PConnectionManager.performanceMode }
                .serviceClass(P2PConnectionManager.serviceClass)
        )

        return connection
    }
}

extension WAError {
    var message: String {
        switch self {
        case .noPairedDevices(_): return "No Paired Devices."
        case .publisherTimeout(_): return "Timed out. Tap Start Publishing to restart."
        case .subscriberTimeout(_): return "Timed out. Tap Start Browsing to restart."
        case .connectionIdleTimeout(_): return "Timed out due to inactivity. Try setting up a new connection."
        case .connectionFailed(_): return "Failed to connect. Try attempting the connection again."
        case .connectionTerminated(_): return "Connection terminated. Try setting up a new connection."
        default: return "Try again later."
        }
    }
}

extension WAPerformanceReport {
    var displayString: String {
        let signalStrength: String = if let signal = self.signalStrength { String(format: "%.2f", signal) } else { "(unknown)" }
        let latencyMilliseconds: Double? = self.transmitLatency[P2PConnectionManager.serviceClass.accessCategory]?.average?.milliseconds
        let latencyText: String = if let latencyMilliseconds { String(format: "%.2f", latencyMilliseconds) } else { "(unknown)" }
        return "Signal Strength: \(signalStrength)\nTransmit Latency: \(latencyText)"
    }
}

extension Duration {
    // Converts the duration to milliseconds.
    var milliseconds: Double {
        return Double(self.components.seconds * 1000) + Double(self.components.attoseconds) / Double(1_000_000_000_000_000)
    }
}

extension NWParameters.ServiceClass  {
    var accessCategory: WAAccessCategory {
        switch self {
        case .bestEffort: .bestEffort
        case .background: .background
        case .interactiveVideo: .interactiveVideo
        case .interactiveVoice: .interactiveVoice
        default : .bestEffort
        }
    }
}


extension NetworkConnection {
    // wifiAware will return nil until the NetworkConnection.state becomes `ready`
    var pairedDevice: WAPairedDevice? {
        get async throws {
            try await self.currentPath?.wifiAware?.endpoint.device
        }
    }
    
    var performanceReport: WAPerformanceReport? {
        get async throws {
            try await self.currentPath?.wifiAware?.performance
        }
    }
}


extension NetworkConnection.State {
    var displayString: String {
        switch self {
        case .setup:
            "Setting Up"
        case .waiting(_):
            "Waiting"
        case .preparing:
            "Preparing"
        case .ready:
            "Ready"
        case .failed(_):
            "Failed"
        case .cancelled:
            "Cancelled"
        @unknown default:
            "Unknown State"
        }
    }
}
