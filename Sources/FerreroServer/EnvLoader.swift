//
//  EnvLoader.swift
//  CroissantServer
//
//  Created by Marina Eremenko on 11.07.2025.
//
import Foundation

func loadEnvFile() {
    let fm = FileManager.default
    let path = fm.currentDirectoryPath + "/.env"

    print("🔎 Пытаемся загрузить .env по пути: \(path)")

    guard let data = try? String(contentsOfFile: path) else {
        print("⚠️ .env файл не найден по пути \(path)")
        return
    }

    for line in data.split(separator: "\n") {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("#") else { continue }

        let parts = trimmed.split(separator: "=", maxSplits: 1)
        if parts.count == 2 {
            let key = String(parts[0]).trimmingCharacters(in: .whitespaces)
            let value = String(parts[1]).trimmingCharacters(in: .whitespaces)
            setenv(key, value, 1)
        }
    }

    print("✅ .env успешно загружен из \(path)")
}
