//
//  File.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. Web Gemini 4 Hydrogen
//

import Foundation

enum AccessPointParser {
    
    static func parse(at url: URL, tsFileSize: Int64) -> ([AccessPoint], AccessPointLayout) {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe),
              data.count >= 16 else {
            return ([], .unknown)
        }
        
      
      /// Populate an array to be used to Dynamically determine field order in file by examining the first few records
        let recordSize = 16
        let count = data.count / recordSize
        let sampleLimit = min(count, 16)
        
        var col0Samples: [UInt64] = []
        var col1Samples: [UInt64] = []
        
        data.withUnsafeBytes { rawBuffer in
            for i in 0..<sampleLimit {
                let offset = i * recordSize
                guard offset + 8 < rawBuffer.count else { continue }
                let v0 = UInt64(bigEndian: rawBuffer.loadUnaligned(fromByteOffset: offset, as: UInt64.self))
                let v1 = UInt64(bigEndian: rawBuffer.loadUnaligned(fromByteOffset: offset + 8, as: UInt64.self))
                col0Samples.append(v0)
                col1Samples.append(v1)
            }
        }
        
        let layout = detectLayout(
            col0: col0Samples,
            col1: col1Samples,
            tsFileSize: UInt64(max(0, tsFileSize))
        )
        let isInverted = (layout == .ptsThenOffset)
        
        var points: [AccessPoint] = []
        points.reserveCapacity(count)
        
        data.withUnsafeBytes { rawBuffer in
            for i in 0..<count {
                let offset = i * recordSize
                guard offset + 8 < rawBuffer.count else { continue }
                let first  = UInt64(bigEndian: rawBuffer.loadUnaligned(fromByteOffset: offset, as: UInt64.self))
                let second = UInt64(bigEndian: rawBuffer.loadUnaligned(fromByteOffset: offset + 8, as: UInt64.self))
                
                if isInverted {
                    points.append(AccessPoint(byteOffset: second, pts: first))
                } else {
                    points.append(AccessPoint(byteOffset: first, pts: second))
                }
            }
        }
        
        return (points, layout)
    }
    
    /// Scores both 64-bit columns across sample records to distinguish file offsets from 90kHz PTS timestamps.
    private static func detectLayout(col0: [UInt64], col1: [UInt64], tsFileSize: UInt64) -> AccessPointLayout {
        guard !col0.isEmpty else { return .unknown }
        
        func offsetLikelihoodScore(_ values: [UInt64]) -> Int {
            var score = 0
            
            // 1. Strict monotonic increase (PTS can wrap at 33-bit boundary; file offsets strictly grow)
            var isStrictlyIncreasing = true
            for i in 1..<values.count {
                if values[i] <= values[i - 1] {
                    isStrictlyIncreasing = false
                    break
                }
            }
            if isStrictlyIncreasing && values.count > 1 {
                score += 30
            }
            
            // 2. MPEG-2 TS 188-byte packet alignment
            let aligned188Count = values.filter { $0 % 188 == 0 }.count
            if aligned188Count == values.count {
                score += 50
            } else if aligned188Count > values.count / 2 {
                score += 20
            }
            
            // 3. Bounds check against actual .ts file size
            if tsFileSize > 0 {
                let withinBounds = values.allSatisfy { $0 < tsFileSize }
                score += withinBounds ? 20 : -40
            }
            
            // 4. First keyframe offset is typically near byte 0 (< 10MB)
            if let first = values.first, first < 10_000_000 {
                score += 15
            }
            
            return score
        }
        
        let score0 = offsetLikelihoodScore(col0)
        let score1 = offsetLikelihoodScore(col1)
        
        return score1 > score0 ? .ptsThenOffset : .offsetThenPTS
    }
}
