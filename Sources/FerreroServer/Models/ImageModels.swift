//
//  File.swift
//  FerreroServer
//
//  Created by Marina Eremenko on 19.11.2025.
//

import Foundation
import Vapor

struct AnalyzeResponse: Content {
    let object: String
    let environment: String
}

struct GenerateResponse: Content {
    let object: String
    let url: String
    let duration: Double?
}
