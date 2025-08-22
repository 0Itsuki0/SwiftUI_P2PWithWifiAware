//
//  P2PConnectionManager.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/21.
//

import SwiftUI
import WiFiAware
import Network


typealias _ApplicationProtocol = Coder<NetworkEvent, NetworkEvent, NetworkJSONCoder>

// NetworkConnection: Connection to an endpoint on the network to send and receive data
// A subclass of NetworkChannel: https://developer.apple.com/documentation/network/networkchannel
typealias _NetworkConnection = NetworkConnection<_ApplicationProtocol>
typealias NetworkConnectionID = String


// MARK: P2P Configuration Constants
extension P2PConnectionManager {
    // service name same as info.plist
    nonisolated static let serviceName = "_itsuki-service._udp"

    
    // WAPerformanceMode to use for the connections.
    // WAPerformanceMode.bulk: the recommended option for almost all use cases.
    // WAPerformanceMode.realtime used for instances that require low latency.
    // IMPORTANT:
    // Using realtime performance mode can drain a device’s battery, so use it only when it’s required
    static let performanceMode: WAPerformanceMode = .realtime
    static var dataPath: WAPublisherListener.DatapathParameters {
        Self.performanceMode == .realtime ? .realtime : .defaults
    }
    
    // Traffic Service class:
    // interactiveVideo for low latency
    static let serviceClass: NWParameters.ServiceClass = .interactiveVideo
    
}

@Observable
class P2PConnectionManager {
    enum _Error: Error {
        case serviceUnavailable
        var message: String {
            
            switch self {
            case .serviceUnavailable:
                "P2P Service Unavailable."
            }
        }
    }
         
    var error: (any Error)? {
        didSet {
            if let error = self.error {
                print(error.message)
                self.showError = true
            }
        }
    }
    
    var showError: Bool = false {
        didSet {
            if !showError {
                self.error = nil
            }
        }
    }

    // (Device, Connected or not)
    var pairedDevices: [WAPairedDevice: Bool] = [:]
    
    var connections: [NetworkConnectionID : ConnectionInfo] = [:] {
        didSet {
            self.__connections = self.connections
        }
    }
    
    // used for clean up tasks
    @ObservationIgnored
    private var __connections: [NetworkConnectionID : ConnectionInfo]  = [:]
    
    var discoveredEndpoints: [WAEndpoint] = []

    var mode: DeviceDiscoveryMode = .publish {
        didSet {
            if self.mode != oldValue {
                self.isDiscovering = false
            }
        }
    }
    
    var isDiscovering: Bool = false {
        didSet {
            guard self.isDiscovering != oldValue else { return }
            if self.isDiscovering {
                self.startDiscovery()
                return
            }
            self.discoveryTask?.cancel()
            self.discoveryTask = nil
        }
    }
    
    @ObservationIgnored
    private var discoveryTask: Task<Void, Error>?
   
    @ObservationIgnored
    private var pairedDeviceUpdateTask: Task<Void, Error>?

    
    init() {
        self.pairedDeviceUpdateTask = Task {
            do {
                try await self.listenToPairedDeviceChanges()
            } catch(let error) {
                self.error = error
            }
        }
    }
    
    deinit {
        self.discoveryTask?.cancel()
        self.pairedDeviceUpdateTask?.cancel()
        
        for connection in __connections {
            connection.value.receiverTask.cancel()
        }
    }
 
}

// MARK: Public Implementations
extension P2PConnectionManager {
    // send from browser to listener to start a connection
    func makeConnection(to endpoint: WAEndpoint) async throws {
        let connection = endpoint.connection
        try await self.send(.startConnection, to: connection)
        self.addConnection(connection, pairedDevice: endpoint.device)
        self.discoveredEndpoints.removeAll(where: {$0 == endpoint})
    }
    
    func updateCollaborationContent(_ content: CollaborationContent, with connection: _NetworkConnection) async throws {
        try await self.send(.contentEdit(content), to: connection)
        self.connections[connection.id]?.collaborationContent = content
    }
    
    func stopConnection(_ connectionId: NetworkConnectionID) {
        self.connections[connectionId]?.receiverTask.cancel()
        if let removedConnection = connections.removeValue(forKey: connectionId) {
            print("Connection Removed: \(removedConnection)")
        }
    }
}

// MARK: Private Implementations
extension P2PConnectionManager {
    
    private func listenToPairedDeviceChanges() async throws {
        for try await updatedDeviceList in WAPairedDevice.allDevices {
            let devices = Array(updatedDeviceList.values)
            self.pairedDevices = Dictionary(uniqueKeysWithValues: devices.lazy.map { ($0, false) })
        }
    }
    
    
    private func startDiscovery() {
        self.discoveryTask = Task {
            do {
                try await mode == .publish ? self.publishService() : self.browseForService()
            } catch (let error) {
                if self.isDiscovering {
                    self.error = error
                    self.isDiscovering = false
                    return
                }
                // Error also thrown when cancelling the browsing, only logging it out
                print("Error in Discover Task: \(error.message)")
            }
        }
    }
    
    private func publishService() async throws {
        print(#function)
        guard let service = WAPublishableService.p2pService else {
            throw _Error.serviceUnavailable
        }
        
        
        let listenerProvider: ListenerProvider = .wifiAware(.connecting(to: service, from: .allPairedDevices, datapath: Self.dataPath), active: nil)
        
        // Create a listener that advertises a service with a protocol stack to use for listening.
        let listener = try NetworkListener(
            for: listenerProvider,
            using: .parameters {
                Coder(receiving: NetworkEvent.self, sending: NetworkEvent.self, using: NetworkJSONCoder()) {
                    UDP()
                }
            }
                .wifiAware { $0.performanceMode = Self.performanceMode }
                .serviceClass(Self.serviceClass)
            
        ).onStateUpdate { listener, state in
            print("Listener state update: \(String(describing: listener)): \(String(describing: state))")
            
            if case .failed(let nWError) = state {
                // get the underlying wifi aware error
                self.error = nWError.wifiAware ?? nWError
                self.isDiscovering = false
            }
            
            if case .cancelled = state {
                self.isDiscovering = false
            }
        }
        
        // `run()` should only be called once on a listener,
        // and multiple calls to `run()` will throw an exception.
        try await listener
            .run { connection in
                print("Received connection: \(String(describing: connection))")
                
                self.addConnection(connection, pairedDevice: nil)
            }
    }
    
    
    private func browseForService() async throws {
        print(#function)
        guard let service = WASubscribableService.p2pService else {
            throw _Error.serviceUnavailable
        }
        
        let browser = NetworkBrowser(
            for: .wifiAware(.connecting(to: .allPairedDevices, from: service)),
            using: .applicationService.wifiAware({$0.performanceMode = Self.performanceMode}).serviceClass(Self.serviceClass)
        ).onStateUpdate { browser, state in
            print("Browser state update: \(String(describing: browser)): \(String(describing: state))")

            if case .failed(let nWError) = state {
                // get the underlying wifi aware error
                self.error = nWError.wifiAware ?? nWError
                self.isDiscovering = false
            }
            
            if case .cancelled = state {
                self.isDiscovering = false
            }

        }

        // `run()` should only be called once on a browser,
        // and multiple calls to `run()` will throw an exception.
        try await browser.run { endpoints in
            print("Discovered: \(endpoints)")
 
            for endpoint in endpoints {
                if self.discoveredEndpoints.contains(endpoint) {
                    continue
                }
                // since we only have one service, we can only check the device
                // If we have multiple services, we can check the wifiAware.endpoint property on the connection
                if self.connections.contains(where: {$0.value.remoteDevice == endpoint.device}) {
                    continue
                }
                self.discoveredEndpoints.append(endpoint)
            }
        }
    }
    
    
    private func send(_ event: NetworkEvent, to connection: _NetworkConnection) async throws {
        print(#function)
        print(event)
        try await connection.send(event)
    }
    
    
    private func addConnection(_ networkConnection: _NetworkConnection, pairedDevice: WAPairedDevice?) {
        print(#function)

        // state update
        networkConnection.onStateUpdate { connection, state in
            print("connection state update: \(String(describing: state))")
            self.connections[networkConnection.id]?.state = state
            if state == .ready {
                Task {
                    if let device = try? await self.connections[networkConnection.id]?.connection.pairedDevice {
                        self.connections[networkConnection.id]?.remoteDevice = device
                        self.pairedDevices[device] = true
                    }
                }
            }
        }
        
        // receive message
        let receiverTask = Task {
            // messages: https://developer.apple.com/documentation/network/networkchannel/messages
            for try await (message, error) in networkConnection.messages {
                print(message)
                print(error)
                if case .contentEdit(let content) = message {
                    self.connections[networkConnection.id]?.collaborationContent = content
                }
            }
        }

        self.connections[networkConnection.id] = .init(
            connection: networkConnection,
            receiverTask: receiverTask,
            state: networkConnection.state,
            collaborationContent: .init(title: "", content: ""),
            remoteDevice: pairedDevice
        )
        
        if let pairedDevice = pairedDevice {
            self.pairedDevices[pairedDevice] = true
        }

    }
    
}
