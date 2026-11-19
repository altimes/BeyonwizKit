//
//  SeasonEpisode.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 19/11/2026.
//


import Foundation

public struct SeasonEpisode: Sendable, Hashable {
    public let season: Int
    public let episode: Int
    
    public init(season: Int, episode: Int) {
        self.season = season
        self.episode = episode
    }
    
    /// Formats as `S03E06` (zero-padded to at least 2 digits).
    public var code: String {
        String(format: "S%02dE%02d", season, episode)
    }
}

enum EpisodeExtractor {
    
    /// Searches `.eit` descriptions, `.meta` descriptions, and the `.ts` filename for season/episode details.
    static func extract(
        baseName: String,
        metadata: RecordingMetadata?,
        eitInfo: EITInfo?
    ) -> SeasonEpisode? {
        let candidates = [
            eitInfo?.shortDescription,
            eitInfo?.eventName,
            eitInfo?.extendedDescription,
            metadata?.description,
            metadata?.title,
            baseName
        ].compactMap { $0 }.filter { !$0.isEmpty }
        
        for text in candidates {
            if let match = matchSnnEnn(in: text) {
                return match
            }
            if let match = matchSeriesEpisodeWords(in: text) {
                return match
            }
        }
        return nil
    }
    
    /// Matches `S03E06`, `(S03E06)`, `- S3E6`, etc. (case-insensitive).
    private static func matchSnnEnn(in text: String) -> SeasonEpisode? {
        let pattern = #"(?i)\bS(\d{1,2})\s*E(\d{1,3})\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let sRange = Range(match.range(at: 1), in: text),
              let eRange = Range(match.range(at: 2), in: text),
              let season = Int(text[sRange]),
              let episode = Int(text[eRange]) else {
            return nil
        }
        return SeasonEpisode(season: season, episode: episode)
    }
    
    /// Matches `"Series 3, Episode 6"`, `"Series 3 Episode 6"`, `"Season 3, Ep 6"`, etc.
    private static func matchSeriesEpisodeWords(in text: String) -> SeasonEpisode? {
        let pattern = #"(?i)\b(?:Series|Season)\s+(\d{1,2})[\s,;-]+(?:Episode|Ep\.?)\s+(\d{1,3})\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let sRange = Range(match.range(at: 1), in: text),
              let eRange = Range(match.range(at: 2), in: text),
              let season = Int(text[sRange]),
              let episode = Int(text[eRange]) else {
            return nil
        }
        return SeasonEpisode(season: season, episode: episode)
    }
}
