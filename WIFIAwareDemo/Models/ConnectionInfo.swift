//
//  ConnectionInfo.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/23.
//

import SwiftUI
import Network
import WiFiAware

struct ConnectionInfo {
    var connection: _NetworkConnection
    var receiverTask: Task<Void, Error>
    var state: _NetworkConnection.State
    var collaborationContent: CollaborationContent
    var remoteDevice: WAPairedDevice?
}
