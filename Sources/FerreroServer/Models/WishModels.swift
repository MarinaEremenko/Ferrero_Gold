//
//  File.swift
//  FerreroServer
//
//  Created by Marina Eremenko on 18.11.2025.
//

import Foundation
import Vapor

//Пожелание
struct WishRequest: Content {
    let sweetTone: SweetTone
    let words: [String]
}

struct WishResponse: Content {
    let wish: String
}

enum SweetTone: String, Content {
    case мягкость
    case веселье
    case нежность
    case роскошь
    case дерзость
    
    var emotionalStyle: String {
        switch self {
        case .мягкость: return "мягкий, тёплый, спокойный тон"
        case .веселье: return "лёгкий, игривый, жизнерадостный тон"
        case .нежность: return "ласковый, добрый, трогательный тон"
        case .роскошь: return "утончённый, благородный, светский тон"
        case .дерзость: return "смелый, живой, чуть провокационный тон"
        }
    }
}

//Оракул
struct ProphecyResponse: Content {
    let prophecy: String
}

//Рецепт
struct RecipeRequest: Content {
    let words: [String]
}

struct RecipeResponse: Content {
    let recipe: String
}
