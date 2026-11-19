//
//  EITSerializer.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026.
//


import Foundation

enum EITSerializer {
    
    static func serialize(_ info: EITInfo) -> Data {
        var descriptors = Data()
        let langBytes = Array(info.languageCode.padding(toLength: 3, withPad: " ", startingAt: 0).utf8.prefix(3))
        
        // 1. Short Event Descriptor (0x4D)
        let nameBytes = info.eventName.isEmpty ? [] : [UInt8(0x15)] + Array(info.eventName.utf8.prefix(240))
        let shortBytes = info.shortDescription.isEmpty ? [] : [UInt8(0x15)] + Array(info.shortDescription.utf8.prefix(240))
        let shortPayloadLen = 3 + 1 + nameBytes.count + 1 + shortBytes.count
        if shortPayloadLen <= 255 {
            descriptors.append(contentsOf: [0x4D, UInt8(shortPayloadLen)])
            descriptors.append(contentsOf: langBytes)
            descriptors.append(UInt8(nameBytes.count))
            descriptors.append(contentsOf: nameBytes)
            descriptors.append(UInt8(shortBytes.count))
            descriptors.append(contentsOf: shortBytes)
        }
        
        // 2. Extended Event Descriptors (0x4E)
        if !info.extendedDescription.isEmpty {
            let fullExt = Array(info.extendedDescription.utf8)
            var chunks: [[UInt8]] = []
            var idx = 0
            while idx < fullExt.count {
                let end = min(idx + 240, fullExt.count)
                chunks.append([UInt8(0x15)] + Array(fullExt[idx..<end]))
                idx = end
            }
            let lastIdx = UInt8(min(15, chunks.count - 1))
            for (i, chunk) in chunks.prefix(16).enumerated() {
                descriptors.append(contentsOf: [0x4E, UInt8(6 + chunk.count), (UInt8(i) << 4) | lastIdx])
                descriptors.append(contentsOf: langBytes)
                descriptors.append(contentsOf: [0x00, UInt8(chunk.count)])
                descriptors.append(contentsOf: chunk)
            }
        }
        
        // 3. Content Descriptor (0x54)
        if !info.genres.isEmpty {
            let entries = info.genres.prefix(127)
            descriptors.append(contentsOf: [0x54, UInt8(entries.count * 2)])
            for genre in entries {
                descriptors.append(((genre.level1 & 0x0F) << 4) | (genre.level2 & 0x0F))
                descriptors.append(0x00)
            }
        }
        
        // 4. Parental Rating Descriptor (0x55)
        if !info.ratings.isEmpty {
            let entries = info.ratings.prefix(63)
            descriptors.append(contentsOf: [0x55, UInt8(entries.count * 4)])
            for item in entries {
                let cBytes = Array(item.countryCode.padding(toLength: 3, withPad: " ", startingAt: 0).utf8.prefix(3))
                descriptors.append(contentsOf: cBytes)
                descriptors.append(item.rating)
            }
        }
        
      // 5. Assemble Enigma2 12-Byte Event Header + Descriptors
      var output = Data()
      DVBHelpers.appendBigEndian(info.eventID, to: &output)
      
      let (mjd, h, m, s) = DVBHelpers.encodeDate(info.startTime)
      DVBHelpers.appendBigEndian(mjd, to: &output)
      output.append(contentsOf: [h, m, s])
      output.append(DVBHelpers.encodeBCD(info.durationSeconds / 3600))
      output.append(DVBHelpers.encodeBCD((info.durationSeconds % 3600) / 60))
      output.append(DVBHelpers.encodeBCD(info.durationSeconds % 60))
      
      // running_status = 4 (running), free_CA_mode = 0, descriptors_loop_length (12 bits)
      let loopLen = UInt16(descriptors.count)
      output.append(contentsOf: [0x80 | UInt8((loopLen >> 8) & 0x0F), UInt8(loopLen & 0xFF)])
      output.append(descriptors)
      
      return output
    }
}
