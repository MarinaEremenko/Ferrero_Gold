//
//  GPTService.swift
//  CroissantServer
//
//  Created by Marina Eremenko on 10.07.2025.
//
import Foundation
import Vapor
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif



enum GPTService {
    
    // MARK: - Safety check
    static func checkSafety(for imageData: Data) async throws {
        print("🚨 checkSafety was called")
        let base64 = imageData.base64EncodedString()
        let prompt = """
        You are a content moderation filter. Review the image and determine if it contains any of the following:
        
        • Nudity or sexual organs  
        • Violence, blood, or dead bodies  
        • Physical conflict or fights  
        • Real or toy weapons  
        • Military vehicles  
        • Drugs or substance use  
        • Political figures, flags, or symbols  
        • Religious content, temples, or priests  
        • Alcohol, glasses, beer, or wine  
        • People in ambiguous or risky situations
        
        The image is of an animal, food, landscape, or an abstract object — it's safe.
        
        If the image includes anything from the list — reply with "unsafe".  
        If the image is safe — reply with "safe".
        """
        
        let request = OpenAIChatRequest(prompt: prompt, base64Image: base64)
        let result = try await sendToOpenAI(request)
        
        let verdict = result.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        print("🛡check response: \(verdict)")  // ← вот нужный лог
        
        if verdict == "unsafe" || verdict.contains("not allowed") {
            throw Abort(.forbidden, reason: "Image rejected: unsafe or restricted content.")
        }
    }
    
    // MARK: - Object recognition
    static func identify(from imageData: Data) async throws -> (object: String, environment: String) {
        let base64 = imageData.base64EncodedString()
        let prompt = """
               На фото изображён один или несколько объектов. Назови:
               
               1. Главный объект на переднем плане — одним словом или короткой фразой. Это может быть комната, предмет, еда, напитки, растения или животное (например: «улитка», «круглая пицца», «белка сидит», «блинчики», «яйца на тарелке»). Не упоминай людей и части тела.  
               2. Обстановку или фон — в 2–4 словах. Это может быть улица, природа, кухня и т.п. Не описывай сам объект. Не упоминай людей и части тела.
               
               Ответ строго в формате:
               Объект: [object]  
               Окружение: [environment]
               """
        
        let request = OpenAIChatRequest(prompt: prompt, base64Image: base64)
        let result = try await sendToOpenAI(request)
        
        print("📝 GPT raw response:\n\(result)")
        
        let lines = result
            .components(separatedBy: CharacterSet.newlines)
            .map { $0.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).lowercased() }
        
        let object = lines
            .first(where: { $0.starts(with: "объект:") })?
            .replacingOccurrences(of: "объект:", with: "")
            .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines) ?? "object"
        
        let environment = lines
            .first(where: { $0.starts(with: "окружение:") })?
            .replacingOccurrences(of: "окружение:", with: "")
            .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines) ?? "background"
        
        // fallback: если всё сломалось, но одна строка есть — используем её как окружение
        if object == "object", environment == "background", lines.count == 1 {
            return ("unknown", lines[0])
        }
        
        return (object, environment)
    }
    
    // MARK: - Internal: request model
    private struct OpenAIChatRequest: Codable {
        let model = "gpt-4o"
        let messages: [Message]
        let temperature = 0.2
        let max_tokens = 200
        
        init(prompt: String, base64Image: String) {
            messages = [
                .init(role: "user", content: [
                    .init(type: "text", text: prompt, image_url: nil),
                    .init(type: "image_url", text: nil, image_url: .init(url: "data:image/jpeg;base64,\(base64Image)"))
                ])
            ]
        }
        
        struct Message: Codable {
            let role: String
            let content: [Content]
        }
        
        struct Content: Codable {
            let type: String
            let text: String?
            let image_url: ImageURL?
            
            struct ImageURL: Codable {
                let url: String
            }
        }
    }
    
    // MARK: - Internal: sending
    private static func sendToOpenAI(_ request: OpenAIChatRequest) async throws -> String {
        
        if let text = request.messages.first?.content.first(where: { $0.type == "text" })?.text,
           let base64 = request.messages.first?.content.first(where: { $0.type == "image_url" })?.image_url?.url {
            print("📊 Prompt length (chars): \(text.count)")
            print("📊 Base64 image size (chars): \(base64.count)")
        }
        
        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        let apiKey = Environment.get("OPENAI_API_KEY") ?? ""
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.addValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(request)
        
        let (data, _) = try await URLSession.shared.data(for: urlRequest)
        
        print("💬 Raw GPT response:", String(data: data, encoding: .utf8) ?? "nil")
        
        struct OpenAIResponse: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable {
                    let content: String
                }
                let message: Message
            }
            let choices: [Choice]
        }
        
        let decoded = try JSONDecoder().decode(OpenAIResponse.self, from: data)
        return decoded.choices.first?.message.content ?? ""
    }
    
    //Mark: Wish Generation
    static func generateWish(
        sweetTone: SweetTone,
        words: [String],
        on req: Request
    ) async throws -> String {
        
        let systemPrompt = """
            Вы — креативный копирайтер новогоднего шоколадного бренда.
            Вы пишете очень короткие (1–2 предложения) новогодние пожелания на русском.
            Тон тёплый, живой, чуть игривый, но без фамильярности.
            Обращение всегда на «Вы».
            Никаких эмодзи, хэштегов, кавычек вокруг текста.
            """
        
        let joinedWords = words.joined(separator: ", ")
        
        let userPrompt = """
            Сгенерируйте одно новогоднее пожелание от лица бренда на «Вы».
            
            Эмоциональный тон от сладкого: \(sweetTone.rawValue) — \(sweetTone.emotionalStyle).
            
            Ключевые образы (человек их выбрал):
            \(joinedWords)
            
            Требования:
            - 1–2 предложения максимум.
            - Пожелание должно быть цельным, живым и тёплым, а не списком слов.
            - Смыслы ключевых слов должны быть слышны, но не обязательно повторяться буквально.
            - Не упоминать конкретные бренды сладкого и их названия.
            - Без эмодзи, без хэштегов, без кавычек, без обращений «дорогие друзья».
            - Пожелание должно звучать так, будто бренд обращается лично к человеку, но вежливо («Вы»).
            
            Выведите только текст самого пожелания, без пояснений.
            """
        
        struct ChatMessage: Content {
            let role: String
            let content: String
        }
        
        struct ChatRequestBody: Content {
            let model: String
            let messages: [ChatMessage]
            let max_tokens: Int
            let temperature: Double
        }
        
        struct ChatChoice: Decodable {
            struct Message: Decodable {
                let role: String
                let content: String
            }
            let index: Int
            let message: Message
        }
        
        struct ChatResponse: Decodable {
            let choices: [ChatChoice]
        }
        
        let apiKey = Environment.get("OPENAI_API_KEY") ?? ""
        guard apiKey.isEmpty == false else {
            req.logger.error("OPENAI_API_KEY is missing")
            throw Abort(.internalServerError, reason: "Missing OpenAI API key")
        }
        
        let body = ChatRequestBody(
            model: "gpt-4.1-mini",
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(role: "user",   content: userPrompt)
            ],
            max_tokens: 150,
            temperature: 0.9
        )
        
        let response = try await req.client.post(
            URI(string: "https://api.openai.com/v1/chat/completions")
        ) { clientReq in
            try clientReq.content.encode(body, as: .json)
            clientReq.headers.add(name: .authorization, value: "Bearer \(apiKey)")
        }
        
        guard response.status == .ok else {
            let errorBody = (try? response.body?.getString(
                at: 0,
                length: response.body?.readableBytes ?? 0
            )) ?? ""
            req.logger.error("OpenAI wish error: \(response.status.code) \(errorBody)")
            throw Abort(.internalServerError, reason: "OpenAI error for wish")
        }
        
        let decoded = try response.content.decode(ChatResponse.self)
        
        guard let text = decoded.choices.first?.message.content
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty
        else {
            throw Abort(.internalServerError, reason: "Empty wish from OpenAI")
        }
        
        return text
    }
    
    //Generate Prophecy
    static func generateProphecy(
        on req: Request
    ) async throws -> String {
        
        
        let systemPrompt = """
            Вы — креативный копирайтер новогоднего шоколадного бренда.
            Вы пишете очень короткие (1 предложение) новогодние магические пророчества на русском на корпоративную новогоднюю тематику.
            Тон магический, чуть игривый, но без фамильярности.
            Обращение всегда на «Вы».
            Никаких эмодзи, хэштегов, кавычек вокруг текста.
            """

        
        let userPrompt = """
        Сгенерируйте одно новогоднее корпоративное магическое пророчество от лица бренда на «Вы» для 2026 года.

        Примеры:
        – Снегопад идей накроет Ваш отдел, так что готовьте лопату.
        – Сделайте три добрых дела и одно глупое — и Вселенная всё зачтёт.
        – На Вас внезапно снизойдёт вдохновение прямо посреди отчёта.

        Требования:
        - 1 предложение максимум.
        - Чёткие, правильные склонения и спряжения.
        - Пророчество должно быть цельным, не списком слов.
        - Без эмодзи, хэштегов, кавычек и фраз вроде «дорогие друзья».
        - Обращение строго на «Вы».
        - Атмосфера Нового года обязательно присутствует.
        - Разрешён лёгкий корпоративный юмор.
        - Темы, которые можно вплетать: KPI, отдел, бренд, продажи, отчёты, вдохновение, планы.

        Выведите только текст пророчества, без пояснений.
        """
        
        struct ChatMessage: Content {
                let role: String
                let content: String
            }
            
            struct ChatRequestBody: Content {
                let model: String
                let messages: [ChatMessage]
                let max_tokens: Int
                let temperature: Double
            }
            
            struct ChatChoice: Decodable {
                struct Message: Decodable {
                    let role: String
                    let content: String
                }
                let index: Int
                let message: Message
            }
            
            struct ChatResponse: Decodable {
                let choices: [ChatChoice]
            }
        
        let apiKey = Environment.get("OPENAI_API_KEY") ?? ""
            guard apiKey.isEmpty == false else {
                req.logger.error("OPENAI_API_KEY is missing")
                throw Abort(.internalServerError, reason: "Missing OpenAI API key")
            }
        
        let body = ChatRequestBody(
                model: "gpt-4.1-mini",
                messages: [
                    .init(role: "system", content: systemPrompt),
                    .init(role: "user",   content: userPrompt)
                ],
                max_tokens: 80,
                temperature: 0.95
            )
        
        let response = try await req.client.post(
                URI(string: "https://api.openai.com/v1/chat/completions")
            ) { clientReq in
                try clientReq.content.encode(body, as: .json)
                clientReq.headers.add(name: .authorization, value: "Bearer \(apiKey)")
            }
        
        guard response.status == .ok else {
                let errorBody = (try? response.body?.getString(
                    at: 0,
                    length: response.body?.readableBytes ?? 0
                )) ?? ""
                req.logger.error("OpenAI prophecy error: \(response.status.code) \(errorBody)")
                throw Abort(.internalServerError, reason: "OpenAI error for prophecy")
            }
            
        let decoded = try response.content.decode(ChatResponse.self)
            
            guard let text = decoded.choices.first?.message.content
                .trimmingCharacters(in: .whitespacesAndNewlines),
                  !text.isEmpty
            else {
                throw Abort(.internalServerError, reason: "Empty prophecy from OpenAI")
            }
        
        
        return text
    }
    
    
    static func generateRecipe(
        words: [String],
        on req: Request
    ) async throws -> String {
        
        let systemPrompt = """
        Вы — креативный копирайтер новогоднего шоколадного бренда.
        Вы пишете очень короткие (1 предложение, до ~100 символов) новогодние «рецепты» в метафорическом смысле — как забавные инструкции к Новому году.
        Тон тёплый, чуть весёлый, без фамильярности.
        Обращение всегда на «Вы».
        Никаких эмодзи, хэштегов, кавычек вокруг текста.
        """

        let joinedWords = words.joined(separator: ", ")

        let userPrompt = """
        Сгенерируйте один новогодний корпоративный «рецепт» от лица бренда на «Вы», используя три выбранных «ингредиента»:
        \(joinedWords)

        Это не кулинарный рецепт, а метафорическая инструкция настроения/поведения на Новый год.

        Требования:
        - 1 предложение максимум (короткое, до ~100 символов).
        - Чёткие, правильные склонения и спряжения.
        - Рецепт должен быть цельным, не списком слов.
        - Без эмодзи, хэштегов, кавычек и фраз вроде «дорогие друзья».
        - Обращение строго на «Вы».
        - Атмосфера Нового года обязательно присутствует.
        - Разрешён лёгкий корпоративный юмор.
        - Можно мягко вплетать темы: KPI, отдел, бренд, продажи, отчёты, вдохновение, планы.

        Выведите только текст рецепта, без пояснений.
        """
        
        struct ChatMessage: Content {
                let role: String
                let content: String
            }
            
            struct ChatRequestBody: Content {
                let model: String
                let messages: [ChatMessage]
                let max_tokens: Int
                let temperature: Double
            }
            
            struct ChatChoice: Decodable {
                struct Message: Decodable {
                    let role: String
                    let content: String
                }
                let index: Int
                let message: Message
            }
            
            struct ChatResponse: Decodable {
                let choices: [ChatChoice]
            }
        
        let apiKey = Environment.get("OPENAI_API_KEY") ?? ""
        guard apiKey.isEmpty == false else {
            req.logger.error("OPENAI_API_KEY is missing")
            throw Abort(.internalServerError, reason: "Missing OpenAI API key")
        }
        
        let body = ChatRequestBody(
                model: "gpt-4.1-mini",
                messages: [
                    .init(role: "system", content: systemPrompt),
                    .init(role: "user",   content: userPrompt)
                ],
                max_tokens: 80,
                temperature: 0.95
            )
        
        let response = try await req.client.post(
                URI(string: "https://api.openai.com/v1/chat/completions")
            ) { clientReq in
                try clientReq.content.encode(body, as: .json)
                clientReq.headers.add(name: .authorization, value: "Bearer \(apiKey)")
            }
        
        guard response.status == .ok else {
                let errorBody = (try? response.body?.getString(
                    at: 0,
                    length: response.body?.readableBytes ?? 0
                )) ?? ""
                req.logger.error("OpenAI recipe error: \(response.status.code) \(errorBody)")
                throw Abort(.internalServerError, reason: "OpenAI error for recipe")
            }
            
        let decoded = try response.content.decode(ChatResponse.self)
            
            guard let text = decoded.choices.first?.message.content
                .trimmingCharacters(in: .whitespacesAndNewlines),
                  !text.isEmpty
            else {
                throw Abort(.internalServerError, reason: "Empty recipe from OpenAI")
            }
        
        
        return text
    }
}

enum GPTError: Error {
    case contentBlocked
}


