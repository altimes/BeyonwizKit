//
//  File.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. Web Gemini 4 Hydrogen
//

import Foundation
/*
enum SidecarParser {
    
    // MARK: - .ts.meta (UTF-8 Newline-Delimited Text)
    static func parseMeta(at url: URL) -> RecordingMetadata? {
        guard let content = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }
        
        // Enigma2 .ts.meta format lines:
        // 0: Service Reference
        // 1: Title
        // 2: Description / Synopsis
        // 3: Recording Start Time (Unix Epoch)
        // 4: Tags (space-separated)
        // 5: Length in 90kHz PTS (optional)
        // 6: File size in bytes (optional)
        let lines = content.components(separatedBy: .newlines)
        guard lines.count >= 4 else { return nil }
        
        let serviceRef = lines[0].trimmingCharacters(in: .whitespaces)
        let title = lines[1].trimmingCharacters(in: .whitespaces)
        let description = lines[2].trimmingCharacters(in: .whitespaces)
        let startTimestamp = TimeInterval(lines[3].trimmingCharacters(in: .whitespaces)) ?? 0
        
        let tags: [String] = lines.count > 4
            ? lines[4].split(separator: " ").map(String.init)
            : []
        
        let lengthPTS: UInt64? = lines.count > 5
            ? UInt64(lines[5].trimmingCharacters(in: .whitespaces))
            : nil
            
        let fileSize: Int64? = lines.count > 6
            ? Int64(lines[6].trimmingCharacters(in: .whitespaces))
            : nil
        
        return RecordingMetadata(
            serviceReference: serviceRef,
            title: title.isEmpty ? url.deletingPathExtension().deletingPathExtension().lastPathComponent : title,
            description: description,
            recordingStartUnix: startTimestamp,
            tags: tags,
            rawLengthPTS: lengthPTS,
            fileSizeBytes: fileSize
        )
    }
    
    // MARK: - .ts.ap (Binary: 16-byte Big-Endian Records)
    static func parseAccessPoints(at url: URL) -> [AccessPoint] {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe),
              data.count >= 16 else {
            return []
        }
        
        let recordSize = 16
        let count = data.count / recordSize
        var points: [AccessPoint] = []
        points.reserveCapacity(count)
        
        data.withUnsafeBytes { rawBuffer in
            for i in 0..<count {
                let offset = i * recordSize
                let rawByteOffset = rawBuffer.loadUnaligned(fromByteOffset: offset, as: UInt64.self)
                let rawPTS = rawBuffer.loadUnaligned(fromByteOffset: offset + 8, as: UInt64.self)
                
                points.append(AccessPoint(
                    byteOffset: UInt64(bigEndian: rawByteOffset),
                    pts: UInt64(bigEndian: rawPTS)
                ))
            }
        }
        
        return points
    }
    
    // MARK: - .ts.cuts (Binary: 12-byte Big-Endian Records)
    static func parseCuts(at url: URL) -> [CutEntry] {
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
    
    /// Serialises updated cut entries back into Enigma2 `.ts.cuts` big-endian binary format.
    static func serializeCuts(_ cuts: [CutEntry]) -> Data {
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
 */
