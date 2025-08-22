//
//  NetworkEvent.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/23.
//

import SwiftUI

enum NetworkEvent: Codable, Sendable {
    // send from browser to
    // make a connection between the browser and publisher
    case startConnection
    case contentEdit(CollaborationContent)
}

struct CollaborationContent: Codable, Sendable, Equatable {
    var title: String
    var content: String
}
