//
//  ContentCollaborationView.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/23.
//


import SwiftUI
import Combine
import WiFiAware
import Network

struct ContentCollaborationView: View {
    var connectionId: NetworkConnectionID

    @Environment(P2PConnectionManager.self) private var connectionManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var title: String = ""
    @State private var content: String = ""

    @State private var showStateUnavailableAlert: Bool = false
    @State private var performanceReport: WAPerformanceReport? = nil
    
    // a simple lock
    @State private var isRemoteUpdate: Bool = false
    
    @State private var cancellable: (any Cancellable)? = nil

    var body: some View {

        VStack(spacing: 24) {
            VStack(alignment: .trailing) {
                Text("Collaborating with \(connectionManager.connections[connectionId]?.remoteDevice?.displayName ?? "(Unknown Device)")")
                if let performanceReport = self.performanceReport {
                    Text(performanceReport.displayString)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.trailing)
            .padding(.leading, 48)
            .frame(maxWidth: .infinity, alignment: .trailing)

            
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Title")
                    .fontWeight(.semibold)
                    .font(.title3)
                
                TextField("", text: $title)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 8)
                    .background(RoundedRectangle(cornerRadius: 8).stroke(.secondary))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Content")
                    .fontWeight(.semibold)
                    .font(.title3)
                
                TextField("", text: $content, axis: .vertical)
                    .lineLimit(3...)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 8)
                    .background(RoundedRectangle(cornerRadius: 8).stroke(.secondary))
            }
             
        }
        .navigationTitle("Collaboration")
        .navigationBarTitleDisplayMode(.inline)
        .padding(.all, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .task {
            self.title = connectionManager.connections[connectionId]?.collaborationContent.title ?? ""
            self.content = connectionManager.connections[connectionId]?.collaborationContent.content ?? ""
        }
        .onAppear {
            self.getPerformanceReport()
            
            self.cancellable = Timer.publish(every: 2.0, on: .main, in: .common).autoconnect()
                .sink(receiveValue: { _ in
                    self.getPerformanceReport()
                })
        }
        .onDisappear {
            self.cancellable?.cancel()
            self.cancellable = nil
        }
        .onChange(of: [title, content], {
            if isRemoteUpdate {
                return
            }
            guard let connection = connectionManager.connections[connectionId] else {
                print("no connection found")
                return
            }
            Task {
                do {
                    try await connectionManager.updateCollaborationContent(.init(title: title, content: content), with: connection.connection)
                } catch(let error) {
                    connectionManager.error = error
                }
            }
        })
        .onChange(of: connectionManager.connections[connectionId]?.collaborationContent, {
            guard let content = connectionManager.connections[connectionId]?.collaborationContent else {
                return
            }
            self.isRemoteUpdate = true
            self.title = content.title
            self.content = content.content
            self.isRemoteUpdate = false
        })
        .onChange(of: connectionManager.connections[connectionId]?.state, {
            if connectionManager.connections[connectionId]?.state != .ready {
                self.showStateUnavailableAlert = true
            }
        })
        .disabled(connectionManager.connections[connectionId]?.state != .ready)
        .alert("Paired Device Unavailable", isPresented: $showStateUnavailableAlert, actions: {
            Button(action: {
                self.dismiss()
            }, label: {
                Text("Back")
            })
            
            Button(action: {
                showStateUnavailableAlert = false
            }, label: {
                Text("Ok")
            })
            
        })
        .toolbar(content: {
            ToolbarItem(placement: .topBarTrailing, content: {
                Button(action: {
                    connectionManager.stopConnection(connectionId)
                    self.dismiss()
                }, label: {
                    Text("Stop")
                        .font(.headline)
                        .foregroundStyle(.red)
                        .padding(.horizontal, 8)
                })
            })
        })
    }
    
    
    private func getPerformanceReport() {
        Task {
            self.performanceReport = try? await connectionManager.connections[connectionId]?.connection.performanceReport
        }
    }

}
