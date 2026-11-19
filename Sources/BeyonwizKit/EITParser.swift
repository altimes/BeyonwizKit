//
//  EITParser.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. Web Gemini 4 Hydrogen
//

import Foundation

enum EITParser {
    
    static func parse(at url: URL) -> EITInfo? {
        guard let raw = try? Data(contentsOf: url), raw.count >= 12 else {
            return nil
        }
        let bytes = Array(raw)
        
        let isFullDVBSection = isFullSectionFormat(bytes)
        let eventOffset = isFullDVBSection ? 14 : 0
        guard bytes.count >= eventOffset + 12 else { return nil }
        
        let serviceID = isFullDVBSection ? readUInt16(bytes, offset: 3) : 0
        let tsID      = isFullDVBSection ? readUInt16(bytes, offset: 8) : 0
        let origNetID = isFullDVBSection ? readUInt16(bytes, offset: 10) : 0
        
        let eventID = readUInt16(bytes, offset: eventOffset)
        let mjd     = readUInt16(bytes, offset: eventOffset + 2)
        let startDate = DVBHelpers.decodeDate(
            mjd: mjd,
            hBCD: bytes.dropFirst(eventOffset + 4).first!,
            mBCD: bytes.dropFirst(eventOffset + 5).first!,
            sBCD: bytes.dropFirst(eventOffset + 6).first!
        )
        let durationSeconds = (DVBHelpers.decodeBCD(bytes.dropFirst(eventOffset + 7).first!) * 3600)
            + (DVBHelpers.decodeBCD(bytes.dropFirst(eventOffset + 8).first!) * 60)
            + DVBHelpers.decodeBCD(bytes.dropFirst(eventOffset + 9).first!)
        
        // Walk all descriptors through the end of the event data
        // (Enigma2 .eit files often leave descriptors_loop_length as 0 even when descriptors follow)
        var cursor = eventOffset + 12
        let loopEnd = isFullDVBSection ? max(cursor, bytes.count - 4) : bytes.count
        
        var language = "eng"
        var eventName = ""
        var shortDesc = ""
        var extendedChunks: [String] = []
        var genres: [EITInfo.ContentGenre] = []
        var ratings: [EITInfo.ParentalRating] = []
        
        while cursor + 2 <= loopEnd {
            let tag = bytes.dropFirst(cursor).first!
            let len = Int(bytes.dropFirst(cursor + 1).first!)
            cursor += 2
            guard len > 0, cursor + len <= loopEnd else { break }
            
            let payload = Array(bytes[cursor..<(cursor + len)])
            parseDescriptor(
                tag: tag,
                payload: payload,
                language: &language,
                eventName: &eventName,
                shortDesc: &shortDesc,
                extendedChunks: &extendedChunks,
                genres: &genres,
                ratings: &ratings
            )
            cursor += len
        }
        
        return EITInfo(
            serviceID: serviceID,
            transportStreamID: tsID,
            originalNetworkID: origNetID,
            eventID: eventID,
            startTime: startDate,
            durationSeconds: durationSeconds,
            languageCode: language,
            eventName: eventName,
            shortDescription: shortDesc,
            extendedDescription: extendedChunks.joined(),
            genres: genres,
            ratings: ratings
        )
    }
    
    private static func isFullSectionFormat(_ bytes: [UInt8]) -> Bool {
        guard bytes.count >= 26, let tableID = bytes.first else { return false }
        guard tableID >= 0x4E && tableID <= 0x6F else { return false }
        let secLen = Int(readUInt16(bytes, offset: 1) & 0x0FFF)
        return (secLen + 3) == bytes.count
    }
    
    private static func parseDescriptor(
        tag: UInt8,
        payload: [UInt8],
        language: inout String,
        eventName: inout String,
        shortDesc: inout String,
        extendedChunks: inout [String],
        genres: inout [EITInfo.ContentGenre],
        ratings: inout [EITInfo.ParentalRating]
    ) {
        switch tag {
        case 0x4D where payload.count >= 5:
            if let lang = String(bytes: payload.prefix(3), encoding: .ascii) {
                language = lang
            }
            let nameLen = Int(payload.dropFirst(3).first!)
            let nameEnd = 4 + nameLen
            guard nameEnd <= payload.count else { return }
            let decodedName = DVBHelpers.decodeString(Data(payload[4..<nameEnd]))
            if !decodedName.isEmpty { eventName = decodedName }
            
            if nameEnd < payload.count {
                let textLen = Int(payload.dropFirst(nameEnd).first!)
                let textStart = nameEnd + 1
                if textStart + textLen <= payload.count {
                    let decodedShort = DVBHelpers.decodeString(Data(payload[textStart..<(textStart + textLen)]))
                    if !decodedShort.isEmpty { shortDesc = decodedShort }
                }
            }
            
        case 0x4E where payload.count >= 6:
            let itemsLen = Int(payload.dropFirst(4).first!)
            let textLenIdx = 5 + itemsLen
            guard textLenIdx < payload.count else { return }
            let textLen = Int(payload.dropFirst(textLenIdx).first!)
            let textStart = textLenIdx + 1
            if textStart + textLen <= payload.count {
                extendedChunks.append(DVBHelpers.decodeString(Data(payload[textStart..<(textStart + textLen)])))
            }
            
        case 0x54:
            var idx = 0
            while idx + 1 < payload.count {
                let nibble = payload.dropFirst(idx).first!
                genres.append(EITInfo.ContentGenre(level1: (nibble >> 4) & 0x0F, level2: nibble & 0x0F))
                idx += 2
            }
            
        case 0x55:
            var idx = 0
            while idx + 3 < payload.count {
                let country = String(bytes: payload[idx..<(idx + 3)], encoding: .ascii) ?? "AUS"
                let ratingByte = payload.dropFirst(idx + 3).first!
                ratings.append(EITInfo.ParentalRating(countryCode: country, rating: ratingByte))
                idx += 4
            }
            
        default:
            break
        }
    }
    
    private static func readUInt16(_ bytes: [UInt8], offset: Int) -> UInt16 {
        let hi = UInt16(bytes.dropFirst(offset).first!)
        let lo = UInt16(bytes.dropFirst(offset + 1).first!)
        return (hi << 8) | lo
    }
}
