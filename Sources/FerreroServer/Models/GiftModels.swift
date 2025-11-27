//
//  File.swift
//  FerreroServer
//
//  Created by Marina Eremenko on 19.11.2025.
//

import Foundation
import Vapor

struct GiftState: Content {
    let wishText: String?
    let boxId: String?
    let wrapId: String?
    let ribbonId: String?
}


enum GiftService {
    static func giftState(for userId: String) throws -> GiftState {
        // берём все события
        let events = try StatsService.loadEvents()

        // фильтруем по userId
        let userEvents = events.filter { $0.userId == userId }

        // по каждому виду – берём самое позднее
        let wish = userEvents
            .filter { $0.kind == .giftWish }
            .last?.payload["wishText"]

        let boxId = userEvents
            .filter { $0.kind == .giftBox }
            .last?.payload["boxId"]

        let wrapId = userEvents
            .filter { $0.kind == .giftWrap }
            .last?.payload["wrapId"]

        let ribbonId = userEvents
            .filter { $0.kind == .giftRibbon }
            .last?.payload["ribbonId"]

        return GiftState(
            wishText: wish,
            boxId: boxId,
            wrapId: wrapId,
            ribbonId: ribbonId
        )
    }
}
