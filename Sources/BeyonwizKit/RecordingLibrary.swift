//
//  File.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. Web Gemini 4 Hydrogen
//

import Foundation
import Observation

@MainActor
@Observable
public final class RecordingLibrary {
    public private(set) var recordings: [BeyonwizRecording] = []
    public private(set) var isScanning: Bool = false
    public private(set) var selectedDirectory: URL?
    
    public init() {}
    
    /// Scans a folder for Beyonwiz T4 recording bundles, caching sidecars while keeping `.ts` streams on disk.
    public func loadDirectory(_ directoryURL: URL) async throws {
        isScanning = true
        selectedDirectory = directoryURL
        defer { isScanning = false }
        
        let fileManager = FileManager.default
        let keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey]
        
        let contents = try fileManager.contentsOfDirectory(
            at: directoryURL,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        )
        
        let tsFiles = contents.filter { $0.pathExtension.lowercased() == "ts" }
        
        let loadedRecordings = await withTaskGroup(of: BeyonwizRecording?.self) { group in
            for tsURL in tsFiles {
                group.addTask {
                    Self.buildRecordingBundle(for: tsURL)
                }
            }
            
            var results: [BeyonwizRecording] = []
            for await item in group {
                if let item {
                    results.append(item)
                }
            }
            return results
        }
        
        self.recordings = loadedRecordings.sorted { lhs, rhs in
            let dateA = lhs.metadata?.recordingStartUnix ?? 0
            let dateB = rhs.metadata?.recordingStartUnix ?? 0
            if dateA != dateB {
                return dateA > dateB
            }
            return lhs.baseName.localizedStandardCompare(rhs.baseName) == .orderedDescending
        }
    }
    
    // MARK: - Discrete Sidecar Save Operations
    
    public func saveMetadata(_ metadata: RecordingMetadata, for recordingID: BeyonwizRecording.ID) throws {
        guard let index = recordings.firstIndex(where: { $0.id == recordingID }) else { return }
        
        let recording = recordings[index]
        let metaURL = URL(fileURLWithPath: recording.tsFileURL.path + ".meta")
        let data = MetaParser.serialize(metadata)
        
        try data.write(to: metaURL, options: .atomic)
        recordings[index].metadata = metadata
      recordings[index].seasonEpisode = EpisodeExtractor.extract(
          baseName: recordings[index].baseName,
          metadata: recordings[index].metadata,
          eitInfo: recordings[index].eitInfo
      )
    }
    
  public func saveEIT(_ eitInfo: EITInfo, for recordingID: BeyonwizRecording.ID) throws {
      guard let index = recordings.firstIndex(where: { $0.id == recordingID }) else { return }
      
      let recording = recordings[index]
      let eitURL = recording.tsFileURL.deletingPathExtension().appendingPathExtension("eit")
      let data = EITSerializer.serialize(eitInfo)
      
      try data.write(to: eitURL, options: .atomic)
      recordings[index].eitInfo = eitInfo
    recordings[index].seasonEpisode = EpisodeExtractor.extract(
        baseName: recordings[index].baseName,
        metadata: recordings[index].metadata,
        eitInfo: recordings[index].eitInfo
    )
  }

    public func saveCuts(_ cuts: [CutEntry], for recordingID: BeyonwizRecording.ID) throws {
        guard let index = recordings.firstIndex(where: { $0.id == recordingID }) else { return }
        
        let recording = recordings[index]
        let cutsURL = URL(fileURLWithPath: recording.tsFileURL.path + ".cuts")
        let binaryData = CutsParser.serialize(cuts)
        
        try binaryData.write(to: cutsURL, options: .atomic)
        recordings[index].cuts = cuts.sorted { $0.pts < $1.pts }
    }
    
    // MARK: - Private Bundle Builder
    
    nonisolated private static func buildRecordingBundle(for tsURL: URL) -> BeyonwizRecording? {
        let fileManager = FileManager.default
        let basePath = tsURL.path
        let baseName = tsURL.deletingPathExtension().lastPathComponent
        
        let resourceValues = try? tsURL.resourceValues(forKeys: [.fileSizeKey])
        let tsSize = Int64(resourceValues?.fileSize ?? 0)
        
        let metaURL = URL(fileURLWithPath: basePath + ".meta")
        let apURL   = URL(fileURLWithPath: basePath + ".ap")
        let cutsURL = URL(fileURLWithPath: basePath + ".cuts")
        let scURL   = URL(fileURLWithPath: basePath + ".sc")
        let eitURL  = tsURL.deletingPathExtension().appendingPathExtension("eit")
        let metadata = fileManager.fileExists(atPath: metaURL.path)
            ? MetaParser.parse(at: metaURL)
            : nil
            
        let eitInfo = fileManager.fileExists(atPath: eitURL.path)
            ? EITParser.parse(at: eitURL)
            : nil
            
        let (accessPoints, apLayout) = fileManager.fileExists(atPath: apURL.path)
            ? AccessPointParser.parse(at: apURL, tsFileSize: tsSize)
            : ([], .unknown)
            
        let cuts = fileManager.fileExists(atPath: cutsURL.path)
            ? CutsParser.parse(at: cutsURL)
            : []
            
        let hasSC = fileManager.fileExists(atPath: scURL.path)
      
      // Inside buildRecordingBundle(for:):
      let seasonEpisode = EpisodeExtractor.extract(
          baseName: baseName,
          metadata: metadata,
          eitInfo: eitInfo
      )

        return BeyonwizRecording(
            id: basePath,
            baseName: baseName,
            tsFileURL: tsURL,
            tsFileSize: tsSize,
            metadata: metadata,
            eitInfo: eitInfo,
            cuts: cuts,
            accessPoints: accessPoints,
            accessPointLayout: apLayout,
            hasSceneData: hasSC,
            seasonEpisode: seasonEpisode
        )
    }
}
