//
//  CutsEditorView.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026.
//


import SwiftUI

public struct CutsEditorView: View {
    @Binding public var cuts: [CutEntry]
    public let isEditable: Bool
    public var onSave: (([CutEntry]) -> Void)?
    
    @State private var newMarkerSeconds: Double = 0
    @State private var newMarkerType: CutEntry.CutType = .mark
    
    public init(
        cuts: Binding<[CutEntry]>,
        isEditable: Bool = false,
        onSave: (([CutEntry]) -> Void)? = nil
    ) {
        self._cuts = cuts
        self.isEditable = isEditable
        self.onSave = onSave
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if cuts.isEmpty {
                ContentUnavailableView(
                    "No Cut Markers",
                    systemImage: "scissors",
                    description: Text("This recording has no entries in its .ts.cuts file.")
                )
            } else {
                List {
                    ForEach($cuts) { $entry in
                        HStack(spacing: 12) {
                            if isEditable {
                                Picker("Type", selection: $entry.type) {
                                    ForEach(CutEntry.CutType.allCases, id: \.self) { type in
                                        Text(label(for: type)).tag(type)
                                    }
                                }
                                .labelsHidden()
                                .frame(width: 120)
                                
                                TextField("Seconds", value: secondsBinding(for: $entry), format: .number.precision(.fractionLength(2)))
                                    .textFieldStyle(.roundedBorder)
                                    .frame(width: 90)
                                Text("sec")
                                    .foregroundStyle(.secondary)
                            } else {
                                Text(label(for: entry.type))
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(badgeColor(for: entry.type).opacity(0.15))
                                    .foregroundStyle(badgeColor(for: entry.type))
                                    .clipShape(Capsule())
                                
                                Text(formatTimecode(seconds: entry.seconds))
                                    .monospacedDigit()
                                    .font(.body.weight(.medium))
                            }
                            
                            Spacer()
                            
                            Text("PTS: \(entry.pts)")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                            
                            if isEditable {
                                Button(role: .destructive) {
                                    cuts.removeAll { $0.id == entry.id }
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                }
            }
            
            if isEditable {
                Divider()
                HStack {
                    Picker("New Type", selection: $newMarkerType) {
                        ForEach(CutEntry.CutType.allCases, id: \.self) { type in
                            Text(label(for: type)).tag(type)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 120)
                    
                    TextField("Time (s)", value: $newMarkerSeconds, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 80)
                    
                    Button("Add Marker") {
                        let pts = UInt64(max(0, newMarkerSeconds) * 90_000.0)
                        cuts.append(CutEntry(pts: pts, type: newMarkerType))
                        cuts.sort { $0.pts < $1.pts }
                    }
                    
                    Spacer()
                    
                    if let onSave {
                        Button("Save .cuts File") {
                            onSave(cuts)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding([.horizontal, .bottom])
            }
        }
    }
    
    // MARK: - Helpers
    
    private func secondsBinding(for entry: Binding<CutEntry>) -> Binding<Double> {
        Binding(
            get: { entry.wrappedValue.seconds },
            set: { entry.wrappedValue.pts = UInt64(max(0, $0) * 90_000.0) }
        )
    }
    
    private func formatTimecode(seconds: Double) -> String {
        let totalSecs = Int(seconds)
        let h = totalSecs / 3600
        let m = (totalSecs % 3600) / 60
        let s = totalSecs % 60
        let ms = Int((seconds - Double(totalSecs)) * 100)
        return String(format: "%02d:%02d:%02d.%02d", h, m, s, ms)
    }
    
    private func label(for type: CutEntry.CutType) -> String {
        switch type {
        case .cutIn: return "Cut In"
        case .cutOut: return "Cut Out"
        case .mark: return "Bookmark"
        case .lastPlay: return "Last Play"
        }
    }
    
    private func badgeColor(for type: CutEntry.CutType) -> Color {
        switch type {
        case .cutIn: return .green
        case .cutOut: return .red
        case .mark: return .blue
        case .lastPlay: return .orange
        }
    }
}
