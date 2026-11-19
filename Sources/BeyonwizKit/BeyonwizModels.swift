//
//  File.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. using Gemini hydrogen
//

import Foundation

/// Represents a complete Beyonwiz T4 recording bundle.
/// Sidecar metadata and indices are cached in memory; the large .ts file remains on disk as a URL pointer.
public struct BeyonwizRecording: Identifiable, Sendable, Hashable {
    public let id: String
    public let baseName: String
    
    /// Direct pointer to the large .ts media file (not loaded into memory).
    public let tsFileURL: URL
    public let tsFileSize: Int64
    
    /// Cached & editable lightweight sidecar files.
    public var metadata: RecordingMetadata?
    public var eitInfo: EITInfo?
    public var cuts: [CutEntry]
    
    /// Cached keyframe index and detected binary layout.
    public let accessPoints: [AccessPoint]
    public let accessPointLayout: AccessPointLayout
    public let hasSceneData: Bool
  
    /// Extracted season and episode numbers (when present in .eit, .meta, or filename).
    public var seasonEpisode: SeasonEpisode?
  
  /// Programme title annotated with ` - SnnEnn` when episode info is present and not already in the title.
  public var displayTitle: String {
      let rawTitle = metadata?.title ?? eitInfo?.eventName ?? baseName
      guard let ep = seasonEpisode else { return rawTitle }
      if rawTitle.range(of: ep.code, options: .caseInsensitive) != nil {
          return rawTitle
      }
      return "\(rawTitle) - \(ep.code)"
  }

    /// Helper to open an on-demand file handle when ready to scrub or demux the .ts stream.
    public func openStreamHandle() throws -> FileHandle {
        try FileHandle(forReadingFrom: tsFileURL)
    }
    
    /// Finds the nearest keyframe (Access Point) at or before a target 90kHz PTS timestamp.
    public func nearestAccessPoint(forPTS targetPTS: UInt64) -> AccessPoint? {
        guard !accessPoints.isEmpty else { return nil }
        var low = 0
        var high = accessPoints.count - 1
        var bestMatch: AccessPoint? = nil
        
        while low <= high {
            let mid = (low + high) / 2
            let ap = accessPoints[mid]
            if ap.pts <= targetPTS {
                bestMatch = ap
                low = mid + 1
            } else {
                high = mid - 1
            }
        }
        return bestMatch
    }
}

/// Indicates the field order detected inside the `.ts.ap` binary file.
public enum AccessPointLayout: String, Sendable, Hashable {
    case offsetThenPTS // Standard Enigma2: [8B Byte Offset][8B PTS]
    case ptsThenOffset // Inverted Beyonwiz variant: [8B PTS][8B Byte Offset]
    case unknown
}

/*
 /// Editable contents of the plain-text `.ts.meta` file.
public struct RecordingMetadata: Sendable, Hashable {
    public var serviceReference: String
    public var title: String
    public var description: String
    public var recordingStartUnix: TimeInterval
    public var tags: [String]
    public var rawLengthPTS: UInt64?
    public var fileSizeBytes: Int64?
    
    public var recordingDate: Date {
        Date(timeIntervalSince1970: recordingStartUnix)
    }
    
    public init(
        serviceReference: String,
        title: String,
        description: String,
        recordingStartUnix: TimeInterval,
        tags: [String] = [],
        rawLengthPTS: UInt64? = nil,
        fileSizeBytes: Int64? = nil
    ) {
        self.serviceReference = serviceReference
        self.title = title
        self.description = description
        self.recordingStartUnix = recordingStartUnix
        self.tags = tags
        self.rawLengthPTS = rawLengthPTS
        self.fileSizeBytes = fileSizeBytes
    }
}
*/

/// Editable contents of the DVB `.eit` (Event Information Table) binary file.
public struct EITInfo: Sendable, Hashable {
  public struct ContentGenre: Sendable, Hashable, Identifiable {
      public var id: UInt16 { (UInt16(level1) << 8) | UInt16(level2) }
      public var level1: UInt8
      public var level2: UInt8
      
      public init(level1: UInt8, level2: UInt8 = 0x0) {
          self.level1 = level1
          self.level2 = level2
      }
      
      /// Free TV Australia OP-39 Content Nibble Level 1 definitions.
      public static let australianCategories: [(nibble: UInt8, name: String)] = [
          (0x0, "Undefined"),
          (0x1, "Movie"),
          (0x2, "News"),
          (0x3, "Entertainment"),
          (0x4, "Sport"),
          (0x5, "Children's"),
          (0x6, "Music"),
          (0x7, "Arts / Culture"),
          (0x8, "Current Affairs"),
          (0x9, "Education / Information"),
          (0xA, "Infotainment"),
          (0xB, "Special"),
          (0xC, "Comedy"),
          (0xD, "Drama"),
          (0xE, "Documentary"),
          (0xF, "User Defined")
      ]
      
      public var displayName: String {
          let baseName = Self.australianCategories.first { $0.nibble == level1 }?.name ?? "Unknown"
          if level2 == 0x0 {
              return baseName
          }
          return String(format: "%@ (sub: 0x%X)", baseName, level2)
      }
  }
  
  public struct ParentalRating: Sendable, Hashable, Identifiable {
      public var id: String { "\(countryCode)-\(rating)" }
      public var countryCode: String
      public var rating: UInt8
      
      public init(countryCode: String = "AUS", rating: UInt8) {
          self.countryCode = countryCode
          self.rating = rating
      }
      
      /// Canonical Freeview / Free TV Australia OP-44 classification values.
      public enum AustralianRating: UInt8, CaseIterable, Sendable {
          case unrated = 0x00
          case preschool = 0x02 // P
          case children  = 0x04 // C
          case general   = 0x05 // G
          case pg        = 0x07 // PG
          case mature    = 0x09 // M
          case ma15Plus  = 0x0C // MA15+
          case av15Plus  = 0x0D // AV15+
          case r18Plus   = 0x0F // R18+
          
          public var label: String {
              switch self {
              case .unrated:   return "Unrated / Exempt"
              case .preschool: return "P (Preschool)"
              case .children:  return "C (Children)"
              case .general:   return "G (General)"
              case .pg:        return "PG (Parental Guidance)"
              case .mature:    return "M (Mature)"
              case .ma15Plus:  return "MA15+ (Mature Accompanied)"
              case .av15Plus:  return "AV15+ (Adult Violence)"
              case .r18Plus:   return "R18+ (Restricted)"
              }
          }
          
          /// Maps any raw DVB rating byte (0x00..0x0F+) to the corresponding Australian classification.
          public static func from(rawByte: UInt8) -> AustralianRating {
              switch rawByte {
              case 0x00:        return .unrated
              case 0x01...0x02: return .preschool
              case 0x03...0x04: return .children
              case 0x05...0x06: return .general   // 0x05 (and 0x06 on some networks) = G
              case 0x07...0x08: return .pg        // 0x07 / 0x08 = PG
              case 0x09...0x0B: return .mature    // 0x09 / 0x0A / 0x0B = M
              case 0x0C:        return .ma15Plus  // 0x0C = MA15+
              case 0x0D...0x0E: return .av15Plus  // 0x0D / 0x0E = AV15+
              default:          return .r18Plus   // 0x0F+ = R18+
              }
          }
      }
      
      public var australianClassification: String {
          AustralianRating.from(rawByte: rating).label
      }
  }

    public var serviceID: UInt16
    public var transportStreamID: UInt16
    public var originalNetworkID: UInt16
    public var eventID: UInt16
    public var startTime: Date
    public var durationSeconds: Int
    public var languageCode: String
    public var eventName: String
    public var shortDescription: String
    public var extendedDescription: String
    public var genres: [ContentGenre]
    public var ratings: [ParentalRating]
    
    public init(
        serviceID: UInt16 = 0,
        transportStreamID: UInt16 = 0,
        originalNetworkID: UInt16 = 0,
        eventID: UInt16 = 0,
        startTime: Date = Date(),
        durationSeconds: Int = 0,
        languageCode: String = "eng",
        eventName: String = "",
        shortDescription: String = "",
        extendedDescription: String = "",
        genres: [ContentGenre] = [],
        ratings: [ParentalRating] = []
    ) {
        self.serviceID = serviceID
        self.transportStreamID = transportStreamID
        self.originalNetworkID = originalNetworkID
        self.eventID = eventID
        self.startTime = startTime
        self.durationSeconds = durationSeconds
        self.languageCode = languageCode
        self.eventName = eventName
        self.shortDescription = shortDescription
        self.extendedDescription = extendedDescription
        self.genres = genres
        self.ratings = ratings
    }
}

/// A single 16-byte record from `.ts.ap` mapping a 90kHz PTS timestamp to a byte offset in the `.ts` file.
public struct AccessPoint: Sendable, Hashable {
    public let byteOffset: UInt64
    public let pts: UInt64
    
    /// Presentation timestamp converted to seconds (MPEG-2 TS clock runs at 90,000 Hz).
    public var seconds: Double {
        Double(pts) / 90_000.0
    }
}

/// A single 12-byte record from `.ts.cuts` representing bookmarks, commercial cut points, or resume markers.
public struct CutEntry: Sendable, Hashable, Identifiable {
    public enum CutType: UInt32, Sendable, CaseIterable {
        case cutIn = 0      // Start of kept segment / end of ad break
        case cutOut = 1     // End of kept segment / start of ad break
        case mark = 2       // User bookmark / chapter mark
        case lastPlay = 3   // Resume playback position
    }
    
    public var id: UInt64 { pts }
    public var pts: UInt64
    public var type: CutType
    
    public var seconds: Double {
        Double(pts) / 90_000.0
    }
    
    public init(pts: UInt64, type: CutType) {
        self.pts = pts
        self.type = type
    }
}
