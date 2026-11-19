//
//  ServiceReferenceInfo.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026.
//


import Foundation

/// Decoded representation of an Enigma2 Service Reference string (Line 0 of `.ts.meta`).
/// Format: `type:flags:serviceType:sid:tsid:onid:namespace:parentSid:parentTsid:unused[:channelName]`
public struct ServiceReferenceInfo: Sendable, Hashable {
    public let rawString: String
    public let refType: Int
    public let flags: Int
    public let serviceTypeHex: UInt16
    public let serviceID: UInt16
    public let transportStreamID: UInt16
    public let originalNetworkID: UInt16
    public let namespaceHex: UInt32
    public let embeddedChannelName: String?
    
    public init(rawString: String) {
        self.rawString = rawString
        let parts = rawString.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        
        self.refType           = Int(parts.first ?? "") ?? 1
        self.flags             = Int(parts.dropFirst(1).first ?? "") ?? 0
        self.serviceTypeHex    = UInt16(parts.dropFirst(2).first ?? "", radix: 16) ?? 0
        self.serviceID         = UInt16(parts.dropFirst(3).first ?? "", radix: 16) ?? 0
        self.transportStreamID = UInt16(parts.dropFirst(4).first ?? "", radix: 16) ?? 0
        self.originalNetworkID = UInt16(parts.dropFirst(5).first ?? "", radix: 16) ?? 0
        self.namespaceHex      = UInt32(parts.dropFirst(6).first ?? "", radix: 16) ?? 0
        
        if parts.count > 10 {
            let trailing = parts.dropFirst(10).joined(separator: ":").trimmingCharacters(in: .whitespaces)
            self.embeddedChannelName = trailing.isEmpty ? nil : trailing
        } else {
            self.embeddedChannelName = nil
        }
    }
    
    public var serviceTypeDescription: String {
        switch serviceTypeHex {
        case 0x01: return "SD Digital TV (MPEG-2)"
        case 0x02: return "Digital Radio"
        case 0x0C: return "Data Broadcast"
        case 0x16: return "SD Digital TV (H.264)"
        case 0x19: return "HD Digital TV (H.264)"
        case 0x1F: return "UHD Digital TV (HEVC)"
        default:   return String(format: "Service Type 0x%02X", serviceTypeHex)
        }
    }
    
    public var deliverySystem: String {
        if namespaceHex == 0xEEEE0000 || (namespaceHex >> 16) == 0xEEEE {
            return "DVB-T / T2 (Terrestrial)"
        } else if (namespaceHex >> 16) == 0xFFFF {
            return "DVB-C (Cable)"
        } else if namespaceHex > 0 {
            return String(format: "DVB-S / S2 (Namespace 0x%08X)", namespaceHex)
        }
        return "Stream / IPTV"
    }
    
    /// Identifies major Australian Free-to-Air broadcaster networks from Original Network ID.
    public var australianNetworkHint: String? {
        switch originalNetworkID {
        case 0x1010: return "ABC Australia"
        case 0x1011: return "Seven Network"
        case 0x1012: return "Nine Network"
        case 0x1013: return "Network 10"
        case 0x3202, 0x1014: return "SBS Australia"
        default: return nil
        }
    }
}

/// Decoded representation of Enigma2 `service_data` (Line 7 of `.ts.meta`), e.g. `f:0,c:000201,c:030201,c:04028a,c:050001`.
public struct ServiceDataInfo: Sendable, Hashable {
    public struct CachedEntry: Sendable, Hashable, Identifiable {
        public var id: String { "\(categoryCode)-\(rawValueHex)" }
        public let categoryCode: String
        public let rawValueHex: String
        public let numericValue: UInt16
        
        public var label: String {
            switch categoryCode {
            case "00": return "Video PID"
            case "01": return "MPEG Audio PID"
            case "02": return "Teletext PID"
            case "03": return "PCR Clock PID"
            case "04": return "AC3 / Dolby Audio PID"
            case "05": return "Video Stream Format"
            case "06": return "AAC / HE-AAC Audio PID"
            case "07": return "DVB Subtitles PID"
            case "08": return "PMT PID"
            case "09": return "Audio Track Info"
            default:   return "Cache Tag \(categoryCode)"
            }
        }
        
        public var formattedValue: String {
            if categoryCode == "05" {
                switch numericValue {
                case 0x0000: return "MPEG-2 Video (0x0000)"
                case 0x0001: return "H.264 / AVC (0x0001)"
                case 0x0024: return "H.265 / HEVC (0x0024)"
                default:     return String(format: "Codec 0x%04X", numericValue)
                }
            }
            return String(format: "0x%04X (%d)", numericValue, numericValue)
        }
    }
    
    public let rawString: String
    public let flagsHex: UInt32?
    public let cachedEntries: [CachedEntry]
    
    public init(rawString: String) {
        self.rawString = rawString
        var parsedFlags: UInt32? = nil
        var entries: [CachedEntry] = []
        
        let tokens = rawString.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        for token in tokens {
            if token.hasPrefix("f:") {
                let hexPart = String(token.dropFirst(2))
                parsedFlags = UInt32(hexPart, radix: 16)
            } else if token.hasPrefix("c:"), token.count >= 6 {
                let body = String(token.dropFirst(2))
                let cat = String(body.prefix(2))
                let valHex = String(body.dropFirst(2))
                let num = UInt16(valHex, radix: 16) ?? 0
                entries.append(CachedEntry(categoryCode: cat, rawValueHex: valHex, numericValue: num))
            }
        }
        
        self.flagsHex = parsedFlags
        self.cachedEntries = entries
    }
}
