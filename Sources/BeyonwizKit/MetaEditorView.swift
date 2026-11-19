//
//  MetaEditorView.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. Web Gemini 4 Hydrogen
//

import SwiftUI

public struct MetaEditorView: View {
    @Binding public var metadata: RecordingMetadata
    public let isEditable: Bool
    public var onSave: ((RecordingMetadata) -> Void)?
    
    @State private var tagsText: String = ""
    
    public init(
        metadata: Binding<RecordingMetadata>,
        isEditable: Bool = false,
        onSave: ((RecordingMetadata) -> Void)? = nil
    ) {
        self._metadata = metadata
        self.isEditable = isEditable
        self.onSave = onSave
    }
    
    private var dateBinding: Binding<Date> {
        Binding(
            get: { Date(timeIntervalSince1970: metadata.recordingStartUnix) },
            set: { metadata.recordingStartUnix = $0.timeIntervalSince1970 }
        )
    }
    
    public var body: some View {
        let ref = metadata.decodedServiceRef
        let svcData = metadata.decodedServiceData
        
        Form {
            Section("Programme Details (.ts.meta)") {
                if isEditable {
                    TextField("Title", text: $metadata.title)
                    DatePicker("Start Time", selection: dateBinding)
                    TextField("Tags (space-separated)", text: $tagsText)
                        .onChange(of: tagsText) { _, newValue in
                            metadata.tags = newValue.split(separator: " ").map(String.init)
                        }
                } else {
                    LabeledContent("Title", value: metadata.title)
                    LabeledContent("Start Time", value: metadata.recordingDate.formatted(date: .abbreviated, time: .shortened))
                    LabeledContent("Tags", value: metadata.tags.isEmpty ? "None" : metadata.tags.joined(separator: ", "))
                }
            }
            
            Section("Description") {
                if isEditable {
                    TextEditor(text: $metadata.description)
                        .frame(minHeight: 75)
                } else {
                    Text(metadata.description.isEmpty ? "No description" : metadata.description)
                        .foregroundStyle(metadata.description.isEmpty ? .secondary : .primary)
                        .textSelection(.enabled)
                }
            }
            
            Section("Service Reference (Line 0)") {
                if isEditable {
                    TextField("Raw Service Ref", text: $metadata.serviceReference)
                        .font(.monospaced(.body)())
                } else {
                    LabeledContent("Raw Reference", value: metadata.serviceReference)
                }
                if let channel = ref.embeddedChannelName {
                    LabeledContent("Channel Name", value: channel)
                }
                if let network = ref.australianNetworkHint {
                    LabeledContent("Broadcaster", value: network)
                }
                LabeledContent("Service Type", value: ref.serviceTypeDescription)
                LabeledContent("Delivery", value: ref.deliverySystem)
                LabeledContent(
                    "DVB IDs (SID / TSID / ONID)",
                    value: String(format: "0x%04X / 0x%04X / 0x%04X", ref.serviceID, ref.transportStreamID, ref.originalNetworkID)
                )
            }
            
            Section("Service Data & Cached PIDs (Line 7)") {
                if isEditable {
                    TextField("Raw Service Data", text: $metadata.serviceData)
                        .font(.monospaced(.body)())
                }
                if metadata.serviceData.isEmpty {
                    Text("No service data present")
                        .foregroundStyle(.secondary)
                } else {
                    if let flags = svcData.flagsHex {
                        LabeledContent("Enigma2 Flags", value: String(format: "0x%X", flags))
                    }
                    ForEach(svcData.cachedEntries) { entry in
                        LabeledContent(entry.label, value: entry.formattedValue)
                    }
                }
            }
            
            Section("Stream Metrics") {
                if let pts = metadata.rawLengthPTS {
                    let seconds = Double(pts) / 90_000.0
                    LabeledContent("Recorded Length", value: Duration.seconds(seconds).formatted(.time(pattern: .hourMinuteSecond)))
                }
                if let size = metadata.fileSizeBytes {
                    LabeledContent("Recorded Size", value: ByteCountFormatter.string(fromByteCount: size, countStyle: .file))
                }
            }
            
            if isEditable, let onSave {
                Section {
                    Button("Save .meta File") {
                        onSave(metadata)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .formStyle(.grouped)
        .onAppear {
            tagsText = metadata.tags.joined(separator: " ")
        }
    }
}
