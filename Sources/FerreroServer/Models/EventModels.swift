//
//  File.swift
//  FerreroServer
//
//  Created by Marina Eremenko on 19.11.2025.
//

import Foundation
import Vapor


enum GameEventKind: String, Content {
    case giftWish   // день 1 – текст пожелания в подарок
    
    case gold
    case giftBox    // день 2 – выбор коробки
    
    case energy
    case giftWrap   // день 3 – выбор упаковки
    
    case totem
    case giftRibbon // день 4 – выбор ленты
    
    case mask
    case prophecy
    case wish
    case recipe
    case team
    case mimic
    case present
    case wrapped
}


struct GameEvent: Content {
    let timestamp: Date
    let userId: String?
    let kind: GameEventKind
    let payload: [String: String]// произвольные поля (словарик)
}


enum EventLogger {
    // Путь к файлу логов на сервере
    private static let logFilePath = "/root/FerreroServer/logs/events.jsonl"
    
    // Очередь записи логов
    private static let queue = DispatchQueue(label: "events-log-queue")
    
    private static let encoder: JSONEncoder = {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        return enc
    }()
    
    // Лог событий
    static func log(_ event: GameEvent, on req: Request) {
        queue.async {
            do {
                let data = try encoder.encode(event)
                guard let line = String(data: data, encoding: .utf8) else {
                    req.logger.error("EventLogger: failed to encode UTF-8 string")
                    return
                }
                try appendLine(line + "\n", to: logFilePath)
            } catch {
                req.logger.error("EventLogger write error: \(error.localizedDescription)")
            }
        }
    }
    
    /// Вспомогательная функция: дописать строку в конец файла
    private static func appendLine(_ text: String, to path: String) throws {
        let fm = FileManager.default
        
        // Создаём файл, если его ещё нет
        if !fm.fileExists(atPath: path) {
            let dir = (path as NSString).deletingLastPathComponent
            if !fm.fileExists(atPath: dir) {
                try fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
            }
            fm.createFile(atPath: path, contents: nil, attributes: nil)
        }
        
        let url = URL(fileURLWithPath: path)
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        
        try handle.seekToEnd()
        if let data = text.data(using: .utf8) {
            handle.write(data)
        }
    }
}
