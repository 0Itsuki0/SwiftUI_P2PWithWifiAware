//
//  Error.swift
//  WIFIAwareDemo
//
//  Created by Itsuki on 2025/08/23.
//

import SwiftUI
import Network
import WiFiAware

extension Error {
    var message: String {
        if let nwError = self as? NWError {
            if let waError = nwError.wifiAware {
                return waError.message
            }
        }
        if let waError = self as? WAError {
            return waError.message
        }

        if let managerError = self as? P2PConnectionManager._Error {
            return managerError.message
        }
        
        return self.localizedDescription
    }
}
