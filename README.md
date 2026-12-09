### Package for development of applications to process beyonwiz t4 / enigma2 recordings.

Exercise is using various AI code generators to automate production of a package using prior,human derived, knowledge of the format of the various files.
Without the prior knowledge the results would have been questionable at best. The, incomplete, llms.txt is ai generated to aid future ai work utilizing the package. AI appears convinced that .sc means either “sidecar” or “scene data”.  I have tried forcing it to read it as structure cache, but it keeps reverting.  For now, I have given up trying to train it……

## Duplicated from the llms.txt
## Architecture & File Conventions

Beyonwiz T4 recordings pair a primary MPEG-2 Transport Stream (`.ts`) with lightweight sidecar files, keeping `.ts` streams on disk via `URL` and `FileHandle` while caching and editing sidecar files in memory.

### Sidecar File Naming Rules
- **`.ts.meta`**: Plain-text UTF-8 Enigma2 recording metadata appended to `.ts` (`recording.ts.meta`).
- **`.ts.ap`**: 16-byte big-endian keyframe access points appended to `.ts` (`recording.ts.ap`).
- **`.ts.cuts`**: 12-byte big-endian bookmarks and commercial cut points appended to `.ts` (`recording.ts.cuts`).
- **`.ts.sc`**: Scene data presence flag (`hasSceneData`) appended to `.ts` (`recording.ts.sc`).
- **`.eit`**: Binary DVB Event Information Table replacing `.ts` (`recording.eit`), supporting Free TV Australia OP-39/OP-44 classifications.

## Public API Reference

### `RecordingLibrary` (`@MainActor @Observable final class`)
Primary state controller for scanning directories and saving sidecars.

- **Properties:** `recordings: [BeyonwizRecording]`, `isScanning: Bool`, `selectedDirectory: URL?`
- **Methods:**
  - `loadDirectory(_ directoryURL: URL) async throws`: Concurrently scans directories using `withTaskGroup` for `.ts` files and builds bundles.
  - `saveMetadata(_:for:)`, `saveEIT(_:for:)`, `saveCuts(_:for:)`: Atomically writes modified sidecars and updates internal states.

### Core Models (`BeyonwizModels.swift`, `RecordingMetadata.swift`, `ServiceMetaDataModels.swift`)
- **`BeyonwizRecording`**: Identifiable/Sendable/Hashable bundle representing a `.ts` file, sidecars (`metadata`, `eitInfo`, `cuts`, `accessPoints`), and stream access helpers (`openStreamHandle()`, `nearestAccessPoint(forPTS:)`).
- **`AccessPoint` & `AccessPointLayout`**: Keyframe position mappings supporting `.offsetThenPTS` and `.ptsThenOffset`.
- **`CutEntry`**: Commercial cut and bookmark entries mapped to `CutType` (`.cutIn`, `.cutOut`, `.mark`, `.lastPlay`).
- **`EITInfo`**: DVB event details, language tags, and Australian Free TV genre/parental rating classifications.
- **`SeasonEpisode`**: Extracted season/episode metadata (`season`, `episode`, `code` like `S01E05`).

## Usage Example

```swift
import SwiftUI
import BeyonwizKit

@MainActor
struct LibraryExampleView: View {
    @State private var library = RecordingLibrary()

    var body: some View {
        List(library.recordings) { recording in
            VStack(alignment: .leading) {
                Text(recording.displayTitle)
                    .font(.headline)
                if let ep = recording.seasonEpisode {
                    Text(ep.code)
                        .font(.subheadline)
                }
                if let rating = recording.eitInfo?.ratings.first {
                    Text(rating.australianClassification)
                        .font(.caption)
                }
            }
        }
        .task {
            let folderURL = URL(fileURLWithPath: "/Volumes/Beyonwiz/movie")
            try? await library.loadDirectory(folderURL)
        }
    }
}
```
