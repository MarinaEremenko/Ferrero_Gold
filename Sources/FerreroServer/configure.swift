import Vapor

final class AccessLogMiddleware: Middleware {
    func respond(to req: Request, chainingTo next: any Responder) -> EventLoopFuture<Response> {
        let ua = req.headers.first(name: .userAgent) ?? "-"
        let ip = req.headers.first(name: "X-Forwarded-For") ?? (req.remoteAddress?.description ?? "-")
        let bodyCount = req.body.data?.readableBytes ?? 0
        let preview = req.body.string?.prefix(500) ?? ""

        req.logger.info("REQ \(req.method.string) \(req.url.path) UA:\(ua) IP:\(ip) len:\(bodyCount) body:\(preview)")

        return next.respond(to: req).map { res in
            req.logger.info("RES \(res.status.code) for \(req.method.string) \(req.url.path)")
            return res
        }
    }
}

public func configure(_ app: Application) throws {
    loadEnvFile() // 🔁 Подгружаем .env вручную
    
    //лог
    app.middleware.use(MiddlewareLogger())

    struct MiddlewareLogger: Middleware {
        func respond(to req: Request, chainingTo next: any Responder) -> EventLoopFuture<Response> {
            if let buffer = req.body.data {
                let bodyString = buffer.getString(at: 0, length: buffer.readableBytes) ?? ""
                req.logger.info("📦 RAW BODY: \(bodyString)")
            } else {
                req.logger.info("📦 RAW BODY: <empty>")
            }
            return next.respond(to: req)
        }
    }
    
    // 🌍 Добавляем поддержку CORS для браузеров
    let corsConfiguration = CORSMiddleware.Configuration(
        allowedOrigin: .all,
        allowedMethods: [.GET, .POST, .OPTIONS],
        allowedHeaders: [.accept, .contentType, .origin, .authorization]
    )
    app.middleware.use(CORSMiddleware(configuration: corsConfiguration))
    
    //логи
    app.middleware.use(AccessLogMiddleware())
    

    // 📂 Подаём статику из папки Public
    app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))

    // 🖼️ Увеличиваем лимит тела запроса до 10MB
    app.routes.defaultMaxBodySize = "10mb"

    // 📌 Регистрируем маршруты
    try routes(app)
    
    app.get("env-test") { req -> String in
            return Environment.get("OPENAI_API_KEY") ?? "❌ not found"
        }
}
