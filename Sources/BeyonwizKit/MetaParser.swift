//
//  File.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. Web Gemini 4 Hydrogent
//

import Foundation

enum MetaParser {
    
    static func parse(at url: URL) -> RecordingMetadata? {
        guard let content = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }
        
        var lines = content.components(separatedBy: .newlines)
        while lines.last?.isEmpty == true {
            lines.removeLast()
        }
        guard lines.count >= 4 else { return nil }
        
        let serviceRef = lines.first!.trimmingCharacters(in: .whitespaces)
        let title = lines.dropFirst(1).first!.trimmingCharacters(in: .whitespaces)
        let description = lines.dropFirst(2).first!.trimmingCharacters(in: .whitespaces)
        let startTimestamp = TimeInterval(lines.dropFirst(3).first!.trimmingCharacters(in: .whitespaces)) ?? 0
        
        let tags: [String] = lines.count > 4
            ? lines.dropFirst(4).first!.split(separator: " ").map(String.init)
            : []
        
        let lengthPTS: UInt64? = lines.count > 5
            ? UInt64(lines.dropFirst(5).first!.trimmingCharacters(in: .whitespaces))
            : nil
            
        let fileSize: Int64? = lines.count > 6
            ? Int64(lines.dropFirst(6).first!.trimmingCharacters(in: .whitespaces))
            : nil
            
        let serviceData: String = lines.count > 7
            ? lines.dropFirst(7).first!.trimmingCharacters(in: .whitespaces)
            : ""
            
        let extraLines: [String] = lines.count > 8
            ? Array(lines.dropFirst(8))
            : []
        
        let fallbackTitle = url.deletingPathExtension().deletingPathExtension().lastPathComponent
        
        return RecordingMetadata(
            serviceReference: serviceRef,
            title: title.isEmpty ? fallbackTitle : title,
            description: description,
            recordingStartUnix: startTimestamp,
            tags: tags,
            rawLengthPTS: lengthPTS,
            fileSizeBytes: fileSize,
            serviceData: serviceData,
            extraLines: extraLines
        )
    }
    
    static func serialize(_ meta: RecordingMetadata) -> Data {
        let cleanTitle = meta.title.replacingOccurrences(of: "\n", with: " ")
        let cleanDesc = meta.description.replacingOccurrences(of: "\n", with: " ")
        let epochInt = Int64(meta.recordingStartUnix)
        let tagsLine = meta.tags.joined(separator: " ")
        
        var lines: [String] = [
            meta.serviceReference,
            cleanTitle,
            cleanDesc,
            "\(epochInt)",
            tagsLine
        ]
        
        let hasTrailing = meta.fileSizeBytes != nil || !meta.serviceData.isEmpty || !meta.extraLines.isEmpty
        
        if let lengthPTS = meta.rawLengthPTS {
            lines.append("\(lengthPTS)")
        } else if hasTrailing {
            lines.append("0")
        }
        
        if let fileSize = meta.fileSizeBytes {
            lines.append("\(fileSize)")
        } else if !meta.serviceData.isEmpty || !meta.extraLines.isEmpty {
            lines.append("0")
        }
        
        if !meta.serviceData.isEmpty || !meta.extraLines.isEmpty {
            lines.append(meta.serviceData)
        }
        
        if !meta.extraLines.isEmpty {
            lines.append(contentsOf: meta.extraLines)
        }
        
        let output = lines.joined(separator: "\n") + "\n"
        return Data(output.utf8)
    }
}
