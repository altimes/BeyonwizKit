//
//  RecordingMetadata.swift
//  BeyonwizKit
//
//  Created by Alan Franklin on 17/11/2026. Web Gemini 4 Hydrogen
//

import Foundation

/// Editable contents of the plain-text `.ts.meta` file.
public struct RecordingMetadata: Sendable, Hashable {
    public var serviceReference: String
    public var title: String
    public var description: String
    public var recordingStartUnix: TimeInterval
    public var tags: [String]
    public var rawLengthPTS: UInt64?
    public var fileSizeBytes: Int64?
    public var serviceData: String
    public var extraLines: [String]
    
    public var recordingDate: Date {
        Date(timeIntervalSince1970: recordingStartUnix)
    }
    
    public var decodedServiceRef: ServiceReferenceInfo {
        ServiceReferenceInfo(rawString: serviceReference)
    }
    
    public var decodedServiceData: ServiceDataInfo {
        ServiceDataInfo(rawString: serviceData)
    }
    
    public init(
        serviceReference: String,
        title: String,
        description: String,
        recordingStartUnix: TimeInterval,
        tags: [String] = [],
        rawLengthPTS: UInt64? = nil,
        fileSizeBytes: Int64? = nil,
        serviceData: String = "",
        extraLines: [String] = []
    ) {
        self.serviceReference = serviceReference
        self.title = title
        self.description = description
        self.recordingStartUnix = recordingStartUnix
        self.tags = tags
        self.rawLengthPTS = rawLengthPTS
        self.fileSizeBytes = fileSizeBytes
        self.serviceData = serviceData
        self.extraLines = extraLines
    }
}
