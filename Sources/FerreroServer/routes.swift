import Vapor

func routes(_ app: Application) throws {
    
    app.on(.OPTIONS, .anything, use: { req in
        return Response(status: .ok)
    })
    
    
    app.get("check-routes") { req in
        return "🆕 Routes обновлены!"
    }
    
    // Тестовые маршруты
    app.get { req async in
        "It works!"
    }

    app.get("hello") { req async -> String in
        "Hello, world!"
    }

    // 🔍 1. Анализ изображения (без генерации)
    app.post("analyze") { req async throws -> AnalyzeResponse in
        struct AnalyzeRequest: Content {
            let imageBase64: String
        }

        let input = try req.content.decode(AnalyzeRequest.self)
        
        guard let imageData = Data(base64Encoded: input.imageBase64) else {
            throw Abort(.badRequest, reason: "Invalid base64")
        }

        try await GPTService.checkSafety(for: imageData)
        let (object, env) = try await GPTService.identify(from: imageData)

        return AnalyzeResponse(object: object, environment: env)
    }
    
    //ПОЖЕЛАНИЕ
    app.post("wish") { req async throws -> WishResponse in
        let body = try req.content.decode(WishRequest.self)

                let text = try await GPTService.generateWish(
                    sweetTone: body.sweetTone,
                    words: body.words,
                    on: req
                )
        
        EventLogger.log(
            GameEvent(
                timestamp: Date(),
                userId: nil,                    // позже id из куки
                kind: .wish,
                payload: [
                    "sweetTone": body.sweetTone.rawValue,
                    "words": body.words.joined(separator: ", "),
                    "wishText": text
                ]
            ),
            on: req
        )
        
        return WishResponse(wish: text)
    }
    
    
    //ПРОРОЧЕСТВО
    app.post("prophecy") { req async throws -> ProphecyResponse in

      let text = try await GPTService.generateProphecy(on: req)
        
        EventLogger.log(
            GameEvent(
                timestamp: Date(),
                userId: nil,                    // позже id из куки
                kind: .prophecy,
                payload: [
                    "prophecyText": text
                ]
            ),
            on: req
        )
        
       return ProphecyResponse(prophecy: text)
    }
    
    
    //РЕЦЕПТ
    app.post("recipe") { req async throws -> RecipeResponse in
        let body = try req.content.decode(RecipeRequest.self)
        
        let text = try await GPTService.generateRecipe(
            words: body.words,
            on: req
        )
        
        EventLogger.log(
            GameEvent(
                timestamp: Date(),
                userId: nil,                    // позже id из куки
                kind: .recipe,
                payload: [
                    "words": body.words.joined(separator: ", "),
                    "recipeText": text
                ]
            ),
            on: req
        )
        
        return RecipeResponse(recipe: text)
    }

    //ЗОЛОТАЯ генерация
    app.on(.POST, "api", "generate-sync", body: .collect(maxSize: "10mb")) { req async throws -> GenerateResponse in
        struct FileUpload: Content {
            var photo: File
        }

        // ⬅️ сначала декодим form-data
        let fileUpload = try req.content.decode(FileUpload.self)

        // читаем бинарник картинки
        guard let imageData = fileUpload.photo.data.getData(
            at: 0,
            length: fileUpload.photo.data.readableBytes
        ) else {
            throw Abort(.badRequest, reason: "Invalid image data")
        }

        // safety + распознавание
        try await GPTService.checkSafety(for: imageData)
        let (object, environment) = try await GPTService.identify(from: imageData)

        let combined = (object + " " + environment).lowercased()

        // запрещёнка — как в generate-task, только без callback
        if GoldContentRules.bannedWords.contains(where: { combined.contains($0) }) {
            req.logger.warning("🚫 Forbidden content detected (sync): \(combined)")

            return GenerateResponse(
                object: "Запрещено",
                url: "",
                duration: 0
            )
        }

        let category = GoldContentRules.guessCategory(from: object)

        let start = Date()
        let imageURL = try await DalleService.generateImage(
            for: object,
            in: environment,
            category: category,
            on: req
        )
        let duration = Date().timeIntervalSince(start)

        req.logger.info("""
        📦 [SYNC] Генерация завершена:
        🔸 object: \(object)
        🔸 url: \(imageURL.absoluteString)
        🔸 duration: \(duration)
        """)
        
        EventLogger.log(
            GameEvent(
                timestamp: Date(),
                userId: nil,           // ID из куки
                kind: .gold,
                payload: [
                    "object": object,
                    "environment": environment,
                    "imageURL": imageURL.absoluteString
                ]
            ),
            on: req
        )

        return GenerateResponse(
            object: object,
            url: imageURL.absoluteString,
            duration: duration
        )
    }
    
}


