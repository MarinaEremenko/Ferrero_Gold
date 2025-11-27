//
//  File.swift
//  FerreroServer
//
//  Created by Marina Eremenko on 19.11.2025.
//

import Foundation
import Vapor


enum StatsService {
    private static let logFilePath = "/root/FerreroServer/logs/events.jsonl"
    
    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()
    
    // MARK: - Вспомогательное: вчерашний интервал по Москве
    
    private static func dayIntervalMoscow(for date: Date) -> (start: Date, end: Date) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Moscow")!
        
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        return (startOfDay, endOfDay)
    }
    
    private static func yesterdayIntervalMoscow() -> (start: Date, end: Date) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Moscow")!
        
        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        let startOfYesterday = calendar.date(byAdding: .day, value: -1, to: startOfToday)!
        
        let endOfYesterday = startOfToday
        return (startOfYesterday, endOfYesterday)
    }
    
    //Helper на выбор дня
    private static func intervalFromQueryDay(_ day: String?) -> (start: Date, end: Date) {
        // если параметр не передан — берём "вчера"
        guard let day = day else {
            return yesterdayIntervalMoscow()
        }
        
        // ожидаем формат "YYYY-MM-DD"
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "Europe/Moscow")
        formatter.dateFormat = "yyyy-MM-dd"
        
        if let date = formatter.date(from: day) {
            return dayIntervalMoscow(for: date)
        } else {
            // если формат кривой — всё равно fallback на вчера
            return yesterdayIntervalMoscow()
        }
    }
    
    
    // MARK: 0 - Чтение всех логов событий
    
    static func loadEvents() throws -> [GameEvent] {
        let fm = FileManager.default
        guard fm.fileExists(atPath: logFilePath) else { return [] }
        
        let url = URL(fileURLWithPath: logFilePath)
        let text = try String(contentsOf: url, encoding: .utf8)
        
        var events: [GameEvent] = []
        for line in text.split(whereSeparator: \.isNewline) {
            if let data = line.data(using: .utf8),
               let event = try? decoder.decode(GameEvent.self, from: data) {
                events.append(event)
            }
        }
        return events
    }
    
    //Фильтрация по дню
    private static func events(forDayString day: String?) throws -> [GameEvent] {
        let all = try loadEvents()
        let (start, end) = intervalFromQueryDay(day)
        return all.filter { $0.timestamp >= start && $0.timestamp < end }
    }
    
    
    // MARK: 1 - Участники пророчества
    
    //Количество участников в пророчестве
    struct ProphecyDailySummary: Content {
        let prophecyText: String
        let participants: Int
    }
    
    static func prophecySummary(day: String?) throws -> ProphecyDailySummary {
        let prophecy = corporateProphecy(day: day)
        let participants = try prophecyUniqueUsersYesterday(day: day)
        
        return ProphecyDailySummary(
            prophecyText: prophecy,
            participants: participants
        )
    }
    
    
    static func prophecyUniqueUsersYesterday(day: String?) throws -> Int {
        let events = try events(forDayString: day)
        let prophecies = events.filter { $0.kind == .prophecy }
        
        // когда появится userId
        let users = prophecies
            .compactMap { $0.userId }
            .filter { !$0.isEmpty }        // защита от пустых строк на всякий случай
        
        return Set(users).count
    }
    
    //MARK: - 2. Корпоративное пророчество
    private static let corporateProphecies: [String] = [
        "В новом году Ваши KPI будут расти так стабильно, что отчёты начнут писать себя сами.",
        "Грядёт год, в котором каждая смелая идея Вашего отдела найдёт своего идеального клиента.",
        "В 2026-м вдохновение будет приходить к Вам не только в дедлайны, но и заранее — пользуйтесь этим.",
        "В ближайшем году бренд заговорит голосами Ваших клиентов — и каждый из них скажет Вам спасибо.",
        "Ваши презентации будут собирать столько аплодисментов, что придётся добавлять слайд с поклоном.",
        "Этот год принесёт Вам проекты, в которых цифры и креатив наконец-то подружатся.",
        "В 2026-м у Вас появится задача, которой Вы сначала испугаетесь — а потом будете ею гордиться.",
        "Каждый отчёт в новом году станет не поводом для стресса, а поводом для гордости.",
        "В новом году Ваш отдел найдёт такой баланс между планами и импровизацией, что даже форс-мажоры будут работать на бренд.",
        "Грядёт год, в котором Вы будете удивлять не только рынок, но и самих себя."
    ]
    
    static func corporateProphecy(day: String?) -> String {
        // Определяем дату, за которую хотим показать пророчество
        let (startOfDay, _) = intervalFromQueryDay(day)
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Moscow")!
        
        // Берём простой "сид" — количество дней от условной нулевой даты
        let reference = Date(timeIntervalSince1970: 0)
        let diff = calendar.dateComponents([.day], from: reference, to: startOfDay).day ?? 0
        
        // Делаем индекс в пределах массива
        let safeIndex = (diff % corporateProphecies.count + corporateProphecies.count) % corporateProphecies.count
        
        return corporateProphecies[safeIndex]
    }
    
    
    
    // MARK: - 3. Рецепты: топ-ингредиенты
    
    struct RecipeStats: Content {
        let topIngredients: [String]
        let totalRecipes: Int
    }
    
    static func recipeStats(topCount: Int = 3, day: String?) throws -> RecipeStats {
        let events = try events(forDayString: day)
        let recipes = events.filter { $0.kind == .recipe }
        
        guard !recipes.isEmpty else {
            return RecipeStats(
                topIngredients: [],
                totalRecipes: 0)
        }
        
        var counter: [String: Int] = [:]
        
        for event in recipes {
            guard let wordsLine = event.payload["words"] else { continue }
            let ingredients = wordsLine
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            
            for ing in ingredients {
                counter[ing, default: 0] += 1
            }
        }
        
        let sorted = counter.sorted { $0.value > $1.value }
        let top = Array(sorted.prefix(topCount).map { $0.key })
        
        return RecipeStats(
            topIngredients: top,
            totalRecipes: recipes.count
        )
    }
    
    // MARK: - 4. Золото: самый популярный объект
    
    struct GoldStats: Content {
        let object: String
        let count: Int
        let sampleImageURL: String?
    }
    
    static func goldStats(day: String?) throws -> GoldStats? {
        let events = try events(forDayString: day)
        let goldEvents = events.filter { $0.kind == .gold }
        
        guard !goldEvents.isEmpty else { return nil }
        
        // Считаем частоту по object
        var counter: [String: Int] = [:]
        for event in goldEvents {
            if let obj = event.payload["object"] {
                counter[obj, default: 0] += 1
            }
        }
        
        guard let (bestObject, bestCount) = counter.max(by: { $0.value < $1.value }) else {
            return nil
        }
        
        // Любая картинка с этим object
        let sampleURL = goldEvents.first {
            $0.payload["object"] == bestObject
        }?.payload["imageURL"]
        
        return GoldStats(
            object: bestObject,
            count: bestCount,
            sampleImageURL: sampleURL
        )
    }
    
    
    
    //MARK Подсчет голосов за прошедший день
    
    struct energyTeamSummary: Content {
        let teamEnergy: String?
        let totalVotes: Int
        let participants: Int
        let distribution: [String: Int]
    }
    
    static func energySummary(day: String?) throws -> energyTeamSummary {
        let events = try events(forDayString: day)
        let energy = events.filter { $0.kind == .energy }
        
        guard !energy.isEmpty else {
            return energyTeamSummary(
                teamEnergy: nil,
                totalVotes: 0,
                participants: 0,
                distribution: [:]
            )
        }
        
        var counter: [String: Int] = [:]
        
        for event in energy {
            if let energyId = event.payload["energyId"] {
                counter[energyId, default: 0] += 1
            }
        }
        
        let totalVotes = energy.count
        let participants = Set(
                energy.compactMap { $0.userId }.filter { !$0.isEmpty }
            ).count
        
        let winning = counter.max(by: { $0.value < $1.value })
        
        return energyTeamSummary (
            teamEnergy: winning?.key,
            totalVotes: totalVotes,
            participants: participants,
            distribution: counter
        )
    }
    
    
    //MARK Подсчет голосов тотема
    
    struct totemTeamCounter: Content {
        let topElements: [String]
        let totalParticipants: Int
        let distribution: [String: Int]
    }
    
    static func totemSummary(day: String?, topCount: Int = 5) throws -> totemTeamCounter {
        
        let events = try events(forDayString: day)
        let totemEvents = events
               .filter { $0.kind == .totem }
               .filter { $0.userId != nil }
           
        
        guard !totemEvents.isEmpty else {
            return totemTeamCounter(
                topElements: [], totalParticipants: 0, distribution: [:]
            )
        }
        let eventsByUser = Dictionary(grouping: totemEvents, by: { $0.userId! })
            
            let dedupedEvents: [GameEvent] = eventsByUser.compactMap { (_, events) in
                events.sorted { $0.timestamp < $1.timestamp }.last
            }
        
        var counter: [String: Int] = [:]
        
        for event in dedupedEvents {
               guard let elementsLine = event.payload["elements"] else { continue }
               
               let ids = elementsLine
                   .split(separator: ",")
                   .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                   .filter { !$0.isEmpty }
               
               for id in ids {
                   counter[id, default: 0] += 1
               }
           }
        
        let sorted = counter.sorted { $0.value > $1.value }
        let top = Array(sorted.prefix(topCount).map { $0.key })
        let totalParticipants = dedupedEvents.count
        
        return totemTeamCounter(
            topElements: top,
            totalParticipants: totalParticipants,
            distribution: counter
        )
    }
    
    //MARK Подсчет выбранных масок, участников, самая популярная маска
    
    struct maskTeamSummary: Content {
        let topMask: String?
        let participants: Int
        let distribution: [String: Int]
    }
    
    static func maskSummary(day: String?) throws -> maskTeamSummary {
        
        let events = try events(forDayString: day)
        let maskEvents = events
               .filter { $0.kind == .mask }
        
        guard !maskEvents.isEmpty else {
            return maskTeamSummary(
                topMask: nil,
                participants: 0,
                distribution: [:])
        }
        
        var lastEventByUser: [String: GameEvent] = [:]
        
        for event in maskEvents {
             guard let userId = event.userId else { continue } // без userId — не считаем в статистику
             
             if let existing = lastEventByUser[userId] {
                 // оставляем более позднее событие
                 if event.timestamp > existing.timestamp {
                     lastEventByUser[userId] = event
                 }
             } else {
                 lastEventByUser[userId] = event
             }
         }
        
        guard !lastEventByUser.isEmpty else {
              return maskTeamSummary(
                  topMask: nil,
                  participants: 0,
                  distribution: [:]
              )
          }
        
        var counter: [String: Int] = [:]
        
        for event in lastEventByUser.values {
                guard let maskId = event.payload["maskId"] else { continue }
                counter[maskId, default: 0] += 1
            }
        
        guard !counter.isEmpty else {
               return maskTeamSummary(
                   topMask: nil,
                   participants: lastEventByUser.count,
                   distribution: [:]
               )
           }
        
        let winning = counter.max(by: { $0.value < $1.value })
        
        return maskTeamSummary(
            topMask: winning?.key,
            participants: lastEventByUser.count,
            distribution: counter)
    }
    
    //MARK Команда
    
    struct teamCounterSummary: Content {
        let topResult: String?
        let participants: Int
        let distribution: [String: Int]
    }
    
    static func teamSummary(day: String?) throws -> teamCounterSummary {
        
        let events = try events(forDayString: day)
        
        let teamEvents = events
               .filter { $0.kind == .team }
        
        guard !teamEvents.isEmpty else {
            return teamCounterSummary(
                topResult: nil,
                participants: 0,
                distribution: [:]
            )
        }
        
        var counter: [String: Int] = [:]
        
        for event in teamEvents {
            if let choice = event.payload["choice"] {
                counter[choice, default: 0] += 1
            }
        }
        
        let winning = counter.max(by: { $0.value < $1.value })
        
        return teamCounterSummary(
            topResult: winning?.key,
            participants: teamEvents.count,
            distribution: counter)
    }
    
    
    //Mark мимическая игра
    
    struct mimicGameSummary: Content {
        let topResults: String?
        let participants: Int
        let totalPlays: Int
        let totalCandies: Int
        let candiesByType: [String: Int]
    }
    
    static func mimicSummary(day: String?) throws -> mimicGameSummary {
        
        let events = try events(forDayString: day)
        
        let mimicEvents = events
               .filter { $0.kind == .mimic }
        
        guard !mimicEvents.isEmpty else {
            return mimicGameSummary(
                topResults: nil,
                participants: 0,
                distribution: [:])
        }
        
        return mimicGameSummary(
            topResults:
            participants:
            distribution:
        )
    }
}
