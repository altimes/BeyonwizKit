//
//  EITEditorView.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. Web Gemini 4 Hydrogen
//

import SwiftUI

public struct EITEditorView: View {
    @Binding public var eitInfo: EITInfo
    public let isEditable: Bool
    public var onSave: ((EITInfo) -> Void)?
    
    public init(
        eitInfo: Binding<EITInfo>,
        isEditable: Bool = false,
        onSave: ((EITInfo) -> Void)? = nil
    ) {
        self._eitInfo = eitInfo
        self.isEditable = isEditable
        self.onSave = onSave
    }
    
    public var body: some View {
        Form {
            Section("DVB Event Info (.eit)") {
                if isEditable {
                    TextField("Event Name", text: $eitInfo.eventName)
                    TextField("Language (ISO 639-2)", text: $eitInfo.languageCode)
                    DatePicker("Broadcast Start (UTC)", selection: $eitInfo.startTime)
                    Stepper(
                        "Duration: \(Duration.seconds(eitInfo.durationSeconds).formatted(.time(pattern: .hourMinuteSecond)))",
                        value: $eitInfo.durationSeconds,
                        in: 0...86_400,
                        step: 60
                    )
                } else {
                    LabeledContent("Event Name", value: eitInfo.eventName.isEmpty ? "Untitled" : eitInfo.eventName)
                    LabeledContent("Language", value: eitInfo.languageCode)
                    LabeledContent("Broadcast Start", value: eitInfo.startTime.formatted(date: .abbreviated, time: .shortened))
                    LabeledContent("Duration", value: Duration.seconds(eitInfo.durationSeconds).formatted(.time(pattern: .hourMinuteSecond)))
                }
            }
            
            Section("Short Synopsis (Tag 0x4D)") {
                if isEditable {
                    TextEditor(text: $eitInfo.shortDescription)
                        .frame(minHeight: 60)
                } else {
                    Text(eitInfo.shortDescription.isEmpty ? "None" : eitInfo.shortDescription)
                        .foregroundStyle(eitInfo.shortDescription.isEmpty ? .secondary : .primary)
                        .textSelection(.enabled)
                }
            }
            
            Section("Extended Description (Tag 0x4E)") {
                if isEditable {
                    TextEditor(text: $eitInfo.extendedDescription)
                        .frame(minHeight: 110)
                } else {
                    Text(eitInfo.extendedDescription.isEmpty ? "None" : eitInfo.extendedDescription)
                        .foregroundStyle(eitInfo.extendedDescription.isEmpty ? .secondary : .primary)
                        .textSelection(.enabled)
                }
            }
            
            Section("Classification & Rating (Tag 0x55)") {
                if eitInfo.ratings.isEmpty && !isEditable {
                    Text("No parental rating descriptor")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(eitInfo.ratings.enumerated()), id: \.offset) { index, rating in
                        if isEditable {
                            HStack {
                                TextField("Country", text: ratingCountryBinding(at: index))
                                    .frame(width: 60)
                                Picker("Classification", selection: ratingLevelBinding(at: index)) {
                                    ForEach(EITInfo.ParentalRating.AustralianRating.allCases, id: \.self) { level in
                                        Text(level.label).tag(level)
                                    }
                                }
                                Button(role: .destructive) {
                                    eitInfo.ratings.remove(at: index)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                        } else {
                            LabeledContent(
                                rating.countryCode,
                                value: "\(rating.australianClassification) [raw: 0x\(String(format: "%02X", rating.rating))]"
                            )
                        }
                    }
                    if isEditable {
                        Button("Add AUS Rating", systemImage: "plus") {
                            eitInfo.ratings.append(
                                EITInfo.ParentalRating(
                                    countryCode: "AUS",
                                    rating: EITInfo.ParentalRating.AustralianRating.general.rawValue
                                )
                            )
                        }
                    }
                }
            }
            
            Section("Content / Genre (Tag 0x54)") {
                if eitInfo.genres.isEmpty && !isEditable {
                    Text("No content descriptor")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(eitInfo.genres.enumerated()), id: \.offset) { index, genre in
                        if isEditable {
                            HStack {
                                Picker("Category", selection: genreLevel1Binding(at: index)) {
                                    ForEach(EITInfo.ContentGenre.australianCategories, id: \.nibble) { item in
                                        Text(String(format: "%@ (0x%X)", item.name, item.nibble)).tag(item.nibble)
                                    }
                                }
                                Button(role: .destructive) {
                                    eitInfo.genres.remove(at: index)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                        } else {
                            LabeledContent(
                                genre.displayName,
                                value: String(format: "0x%X%X", genre.level1, genre.level2)
                            )
                        }
                    }
                    if isEditable {
                        Button("Add Genre", systemImage: "plus") {
                            eitInfo.genres.append(EITInfo.ContentGenre(level1: 0xE, level2: 0x0))
                        }
                    }
                }
            }
            
            if isEditable, let onSave {
                Section {
                    Button("Save .eit File") {
                        onSave(eitInfo)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .formStyle(.grouped)
    }
    
    // MARK: - Safe Index Bindings
    
    private func ratingCountryBinding(at index: Int) -> Binding<String> {
        Binding(
            get: { eitInfo.ratings.indices.contains(index) ? eitInfo.ratings[index].countryCode : "AUS" },
            set: { if eitInfo.ratings.indices.contains(index) { eitInfo.ratings[index].countryCode = $0 } }
        )
    }
    
    private func ratingLevelBinding(at index: Int) -> Binding<EITInfo.ParentalRating.AustralianRating> {
        Binding(
            get: {
                guard eitInfo.ratings.indices.contains(index) else { return .unrated }
                return EITInfo.ParentalRating.AustralianRating.from(rawByte: eitInfo.ratings[index].rating)
            },
            set: {
                if eitInfo.ratings.indices.contains(index) {
                    eitInfo.ratings[index].rating = $0.rawValue
                }
            }
        )
    }
    
    private func genreLevel1Binding(at index: Int) -> Binding<UInt8> {
        Binding(
            get: { eitInfo.genres.indices.contains(index) ? eitInfo.genres[index].level1 : 0x0 },
            set: { if eitInfo.genres.indices.contains(index) { eitInfo.genres[index].level1 = $0 } }
        )
    }
}
