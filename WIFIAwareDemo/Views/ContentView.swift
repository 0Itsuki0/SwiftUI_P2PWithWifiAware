//
//  ContentView.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/21.
//
//

import SwiftUI
import Network

struct ContentView: View {
    @Environment(P2PConnectionManager.self) private var connectionManager
    
    var body: some View {
        @Bindable var connectionManager = connectionManager
        NavigationStack {
            List {
                if !connectionManager.pairedDevices.isEmpty {
                    NavigationLink(destination: {
                        PairedDeviceView()
                            .environment(connectionManager)
                    }, label: {
                        Text("Paired Devices")
                    })
                }
                
                Section {
                    VStack(spacing: 24) {
                        Picker(selection: $connectionManager.mode, content: {
                            Text("Publish")
                                .tag(DeviceDiscoveryMode.publish)
                            Text("Subscribe")
                                .tag(DeviceDiscoveryMode.subscribe)
                        }, label: {})
                        .labelsHidden()
                        .pickerStyle(.segmented)

                        Text(connectionManager.mode == .publish ? "Publisher: App hosts the service and acts as a server that allows incoming connections from other paired devices." : "Subscriber: App uses the service and acts as the client that makes outgoing connections to other paired devices.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                        
                        
                        if !connectionManager.pairedDevices.isEmpty {

                            Toggle(isOn: $connectionManager.isDiscovering, label: {
                                let title = connectionManager.mode == .publish ? "Publishing" : "Browsing"
                                Text(connectionManager.isDiscovering ? String("Stop \(title)") : String("Start \(title)"))
                                    .font(.subheadline)
                            })
                            
                        }
                    }
                }
                
                if connectionManager.pairedDevices.isEmpty {
                    Section {
                        ContentUnavailableView {
                            Label("No Device Paired", systemImage: "ipad.landscape.and.iphone.slash")
                        } description: {
                            Text("Please pair with some devices first.")
                        } actions: {
                            AddPairedDeviceView(discoveryMode: connectionManager.mode, minimumStyle: false)
                        }
                        .listRowBackground(Color.clear)
                    }
                } else {
                    if !connectionManager.discoveredEndpoints.isEmpty {
                        Section("Discovered Endpoints") {
                            ForEach(connectionManager.discoveredEndpoints, id: \.self) { endpoint in
                                EndpointView(endpoint: endpoint)
                            }
                            .onDelete(perform: { indexSet in
                                for index in indexSet.reversed() {
                                    connectionManager.discoveredEndpoints.remove(at: index)
                                }
                            })
                        }
                    }
                    
                    Section("Connections") {
                        if connectionManager.connections.isEmpty {
                            Text("No connections yet.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        
                        let connectionIds = Array(connectionManager.connections.keys)
                        ForEach(connectionIds, id: \.self) { connectionId in
                            NavigationLink(destination: {
                                ContentCollaborationView(connectionId: connectionId)
                                    .environment(connectionManager)
                            }, label: {
                                HStack(alignment: .bottom, spacing: 16) {
                                    let deviceName = connectionManager.connections[connectionId]?.remoteDevice?.displayName ?? "(Unknown Device)"
                                    Text(deviceName)
                                    
                                    Text("(\(connectionManager.connections[connectionId]?.connection.state.displayString ?? "Unknown State"))")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            })
                        }
                    }

                }

            }
            .buttonStyle(.plain)
            .contentMargins(.top, 8)
            .listSectionSpacing(24)
            .navigationTitle("Content Collaboration")
            .navigationSubtitle("P2P With WiFi Aware")
            .navigationBarTitleDisplayMode(.large)
            .toolbar(content: {
                ToolbarItem(placement: .topBarTrailing, content: {
                    AddPairedDeviceView(discoveryMode: connectionManager.mode, minimumStyle: true)
                })
            })
            .alert("Oops!", isPresented: $connectionManager.showError, actions: {
                Button(action: {
                    connectionManager.showError = false
                }, label: {
                    Text("OK")
                })
            }, message: {
                Text("\(connectionManager.error?.message ?? "Unknown Error")")
            })
        }

    }
}
