//
//  DVBHelpers.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. Web Gemini 4 Hyrdogen
//

import Foundation

enum DVBHelpers {
    
    static func decodeBCD(_ byte: UInt8) -> Int {
        Int((byte >> 4) & 0x0F) * 10 + Int(byte & 0x0F)
    }
    
    static func encodeBCD(_ value: Int) -> UInt8 {
        let clamped = max(0, min(99, value))
        return UInt8(((clamped / 10) << 4) | (clamped % 10))
    }
    
    static func decodeDate(mjd: UInt16, hBCD: UInt8, mBCD: UInt8, sBCD: UInt8) -> Date {
        let daysSinceEpoch = Int(mjd) - 40587
        let secondsInDay = (decodeBCD(hBCD) * 3600) + (decodeBCD(mBCD) * 60) + decodeBCD(sBCD)
        return Date(timeIntervalSince1970: TimeInterval(daysSinceEpoch * 86400 + secondsInDay))
    }
    
    static func encodeDate(_ date: Date) -> (UInt16, UInt8, UInt8, UInt8) {
        let totalSeconds = Int(date.timeIntervalSince1970)
        let daysSinceEpoch = totalSeconds / 86400
        let secondsInDay = max(0, totalSeconds % 86400)
        
        let mjd = UInt16(max(0, daysSinceEpoch + 40587))
        let h = secondsInDay / 3600
        let m = (secondsInDay % 3600) / 60
        let s = secondsInDay % 60
        return (mjd, encodeBCD(h), encodeBCD(m), encodeBCD(s))
    }
    
    static func decodeString(_ data: Data) -> String {
        guard let first = data.first else { return "" }
        
        var payload = data
        var preferredEncoding: String.Encoding = .isoLatin1 // DVB default when no prefix byte is present
        
        if first == 0x15 {
            preferredEncoding = .utf8
            payload = data.dropFirst()
        } else if first < 0x20 {
            let skip = (first == 0x10) ? 3 : 1
            payload = data.dropFirst(min(skip, data.count))
            preferredEncoding = (first == 0x10) ? .utf16BigEndian : .isoLatin1
        }
        
        // Replace DVB 0x8A newline control code with '\n' and strip 0x86/0x87 emphasis bytes
        var cleaned = Data(capacity: payload.count)
        for byte in payload {
            if byte == 0x8A {
                cleaned.append(0x0A)
            } else if byte == 0x86 || byte == 0x87 {
                continue
            } else {
                cleaned.append(byte)
            }
        }
        
        if preferredEncoding == .utf8, let str = String(data: cleaned, encoding: .utf8) {
            return str
        }
        if let str = String(data: cleaned, encoding: preferredEncoding) {
            return str
        }
        return String(data: cleaned, encoding: .windowsCP1252)
            ?? String(data: cleaned, encoding: .utf8)
            ?? ""
    }
    
    static func appendBigEndian<T: FixedWidthInteger>(_ value: T, to data: inout Data) {
        var big = value.bigEndian
        withUnsafeBytes(of: &big) { data.append(contentsOf: $0) }
    }
    
    static func computeMPEG2CRC32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            crc ^= UInt32(byte) << 24
            for _ in 0..<8 {
                if (crc & 0x80000000) != 0 {
                    crc = (crc << 1) ^ 0x04C11DB7
                } else {
                    crc <<= 1
                }
            }
        }
        return crc
    }
}
