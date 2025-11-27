//
//  File.swift
//  FerreroServer
//
//  Created by Marina Eremenko on 19.11.2025.
//

import Foundation
import Vapor

// MARK: - Запрещённые слова
enum GoldContentRules {
    static let bannedWords: [String] = [
        "рука", "руке", "руки", "пальцы", "пальцев", "ладонь", "в руке", "в руках",
        "нога", "ноги", "стопа", "ступня", "бедро", "колено", "пятка",
        "плечо", "плечи", "грудь", "груди", "живот", "спина", "туловище", "тело",
        "шея", "голова", "лицо", "лоб", "нос", "глаз", "глаза", "губы", "рот", "подбородок", "ухо", "уши",
        "волосы", "волос", "прическа",
        "человек", "люди", "мужчина", "женщина", "ребёнок", "девочка", "мальчик",
        "держит", "сжимает", "на ладони", "в ладони", "обнимает", "сидит", "стоит", "лежит"
    ]
    
    private static let objectWhitelistEN: [String] = [
        "cup","mug","bottle","thermos","comb","toothbrush","glasses","pencil case","pencil","pen","watch","wallet","passport",
        "bag","keys","tube","cream","nail polish","hair spray","flacon","jar","medal","trophy","makeup bag","glue","glue stick"
    ]
    
    private static let objectWhitelistRU: [String] = [
        "чашка","кружка","бутылка","термос","расческа","расчёска","щетка","щётка","щетка зубная","зубная щетка","зубная щётка",
        "очки","пенал","карандаш","ручка","часы","часы настенные","кошелек","кошелёк","паспорт","сумка","ключи",
        "тюбик","крем","лак для ногтей","лак для волос","флакон","банка","медаль","кубок","косметичка","клей","клей-карандаш"
    ]
    
    
    static func guessCategory(from object: String) -> CroissantCategory {
        let s = object.lowercased()
        let canon = canonicalize(s)
        
        if canon == "cup" || canon == "bottle" || canon == "toothbrush" || canon == "hairbrush" || canon == "comb" {
            return .object
        }
        
        if GoldContentRules.objectWhitelistRU.contains(where: { s.contains($0) }) ||
            GoldContentRules.objectWhitelistEN.contains(where: { s.contains($0) }) {
            return .object
        }
        
        if ["кот","кошка","собака","улитка","птица","рыба","мышь","змея","насекомое","динозавр","грызун","белка","капибара"]
            .contains(where: { s.contains($0) }) {
            return .animal
        } else if ["телефон","ноутбук","камера","экран","планшет","микрофон","смартфон","девайс","компьютер","мышь компьютерная","наушники","пылесос"]
            .contains(where: { s.contains($0) }) {
            return .device
        } else if ["лес","гора","дерево","поле","пляж","горы","деревья","газон","куст","пустыня","песок"]
            .contains(where: { s.contains($0) }) {
            return .landscape
        } else if ["рисунок","карандашный рисунок","эскиз","картина","холст","иллюстрация"]
            .contains(where: { s.contains($0) }) {
            return .drawing
        } else if ["стул","диван","кровать","комната","пол","интерьер","стол","люстра","лампа","кресло","ковер","ванна","туалет","раковина","кран","стиральная машина","когтеточка"]
            .contains(where: { s.contains($0) }) {
            return .room
        } else if ["пицца","бургер","салат","еда","тарелка","котлета","суп","рамен","суши","роллы","хинкали","макароны","спагетти","паста","овощи","помидор","огурец","картошка","пельмени","булка","йогурт"]
            .contains(where: { s.contains($0) }) {
            return .food
        } else if ["машина","велосипед","автобус","поезд","мотоцикл","самолёт","самокат","коньки","санки","беговел","ролики","лыжи","электричка","скейтборд"]
            .contains(where: { s.contains($0) }) {
            return .vehicle
        } else if ["игрушка","медвежонок","кукла","мяч","лего","погремушка"]
            .contains(where: { s.contains($0) }) {
            return .toy
        } else if ["полка","витрина","магазин","супермаркет","тележка","корзинка","касса"]
            .contains(where: { s.contains($0) }) {
            return .store
        } else if ["книга","журнал","газета","страница","обложка"]
            .contains(where: { s.contains($0) }) {
            return .books
        }
        
        
        return .general  // fallback
    }
    
}
