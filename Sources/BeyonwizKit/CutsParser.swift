//
//  CutsParser.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. Web Gemini 4 Hydrogen
//


import Foundation

enum CutsParser {
    
    static func parse(at url: URL) -> [CutEntry] {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe),
              data.count >= 12 else {
            return []
        }
        
        let recordSize = 12
        let count = data.count / recordSize
        var entries: [CutEntry] = []
        entries.reserveCapacity(count)
        
        data.withUnsafeBytes { rawBuffer in
            for i in 0..<count {
                let offset = i * recordSize
                let rawPTS = rawBuffer.loadUnaligned(fromByteOffset: offset, as: UInt64.self)
                let rawType = rawBuffer.loadUnaligned(fromByteOffset: offset + 8, as: UInt32.self)
                
                let pts = UInt64(bigEndian: rawPTS)
                let typeVal = UInt32(bigEndian: rawType)
                
                if let cutType = CutEntry.CutType(rawValue: typeVal) {
                    entries.append(CutEntry(pts: pts, type: cutType))
                }
            }
        }
        
        return entries.sorted { $0.pts < $1.pts }
    }
    
    static func serialize(_ cuts: [CutEntry]) -> Data {
        let sorted = cuts.sorted { $0.pts < $1.pts }
        var data = Data(capacity: sorted.count * 12)
        
        for entry in sorted {
            var bigPTS = entry.pts.bigEndian
            var bigType = entry.type.rawValue.bigEndian
            withUnsafeBytes(of: &bigPTS) { data.append(contentsOf: $0) }
            withUnsafeBytes(of: &bigType) { data.append(contentsOf: $0) }
        }
        
        return data
    }
}
