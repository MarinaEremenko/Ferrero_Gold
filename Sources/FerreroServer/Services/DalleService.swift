//
//  DalleService.swift
//  CroissantServer
//
//  Created by Marina Eremenko on 10.07.2025.
//

import Vapor
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import SwiftGD

enum CroissantCategory {
    case animal, device, landscape, drawing, room, food, vehicle, books, store, toy, produce, general, object
}


private let vesselsEN = ["cup","mug","glass","tumbler","goblet","teacup","coffee mug","thermo mug"]
private let vesselsRU = ["стакан","кружка","чашка","бокал","термокружка","кружечка","стаканчик"]

private let bristledEN = ["toothbrush","brush","hairbrush","comb"]
private let bristledRU = ["щетка","щётка","зубная щетка","зубная щётка","расческа","расчёска","гребень"]

func canonicalize(_ s: String) -> String {
    let x = s.lowercased()
    func has(_ arr: [String]) -> Bool { arr.contains(where: { x.contains($0) }) }
    if has(vesselsEN + vesselsRU) { return "cup" }
    if has(["bottle","бутылка","термос"]) { return "bottle" }
    if has(bristledEN + bristledRU) {
        if x.contains("tooth") || x.contains("зуб") { return "toothbrush" }
        if x.contains("comb") || x.contains("греб") || x.contains("ческ") { return "comb" }
        return "hairbrush"
    }
    return s
}


func objectHints(for canon: String) -> String {
    switch canon {
    case "cup":
        return "Object class is a vessel: visible rim and HOLLOW interior, wall thickness preserved, EXACTLY one handle if present. Do not seal the opening."
    case "bottle":
        return "Bottle/Thermos: cylindrical body, neck + cap. Keep cap threads impression; do not morph into another product."
    case "toothbrush":
        return "Toothbrush: long handle + compact head with dense short bristles, clearly readable as bristles."
    case "hairbrush":
        return "Hairbrush: flat/oval base + many evenly spaced bristles/pins. Keep handle."
    case "comb":
        return "Comb: flat spine + many thin PARALLEL teeth with even gaps. Keep curvature/length."
    default:
        return ""
    }
}

extension CroissantCategory {
    var subPrompt: String {
        switch self {
        case .animal:
            return """
            Reimagine the entire animal — including its head, body, legs, tail, and key features — as a refined, polished gold sculpture. Keep natural anatomy, proportions, and pose fully recognizable. Use subtle surface engraving and micro-relief to suggest fur, feathers, or scales, but always as solid metal, never soft or organic.

            Do NOT add human traits, faces, hands, or any humanoid characteristics.
            Do NOT surround the animal with extra props, crowds, or other creatures — focus on a single, clear hero subject.

            Absolutely no text, letters, numbers, labels, signs, logos, or UI anywhere in the scene.
            """
        case .device:
            return """
            Transform the device — and only the device — into a high-end polished gold sculpture. Preserve all functional details: buttons, ports, screens, hinges, knobs, lenses, bezels.

            Do NOT:
            • add separate gold objects on or around the device
            • simplify its silhouette or remove characteristic parts
            • add hands, fingers, or any body parts holding it
            • morph it into jewelry or a different product category

            The device must remain fully recognizable by shape and structure, only the material changes to glossy, reflective gold.

            Absolutely no text, letters, numbers, labels, signs, logos, or UI anywhere in the scene.
            """
        case .landscape:
            return """
            Identify the main hero object in the landscape (statue, monument, building, bridge, or key structure) and transform only this hero object into a polished gold sculpture. Keep the environment — terrain, sky, trees, water, streets — consistent with the original description.

            Do NOT turn the entire landscape into gold.
            Do NOT introduce crowds, characters, or new large objects.

            The golden hero must stand out clearly, with warm reflections and cinematic lighting, while the rest of the landscape remains natural.

            Absolutely no text, letters, numbers, labels, signs, logos, or billboards anywhere in the scene.
            """
        case .drawing:
            return """
            Reimagine the drawn subject as a real 3D polished gold sculpture inspired by the drawing. Preserve childlike proportions, charm, and silhouette, but render it as a physical solid metal object.

            Do NOT show paper, drawing tools, notebooks, or sketch surfaces.
            Do NOT place a sculpture on top of a sheet — instead, show only the resulting golden sculpture in a clean environment.

            Absolutely no text, letters, numbers, labels, signs, logos, or scribbles anywhere in the scene.
            """
        case .room:
            return """
            Transform the selected furniture piece (sofa, chair, table, lamp, shelf, etc.) into a sculptural polished-gold object while it remains in its original position in the room. Keep all other elements — walls, floor, decor — in their original materials.

            Do NOT scatter extra golden objects around the room.
            Do NOT turn the entire room into gold.

            The furniture piece should read as a premium design object: solid gold with clean reflections, soft warm highlights, and elegant shaping.

            Absolutely no text, letters, numbers, labels, or signs on posters, books, walls, or decor.
            """
        case .food:
            return """
            Turn the main food item into a solid, polished gold sculpture that preserves its silhouette, layers, and structure (slices, toppings, layers, garnish shapes). It should look like a golden replica of the dish, not an abstract blob.

            Do NOT place extra random gold items on the plate.
            Do NOT leave parts of the food in non-gold materials.

            The entire main dish becomes gold, but plates, cutlery, and background remain in realistic materials.

            Absolutely no text, letters, numbers, labels, menus, or packaging text anywhere in the scene.
            """
        case .vehicle:
            return """
            Recreate the entire vehicle as if it were crafted from polished gold: body, doors, wheels, windows, lights, and mirrors remain fully recognizable, only the material changes. Use reflections and specular highlights to emphasize form.

            Do NOT place extra gold props around the vehicle.
            Do NOT add people, drivers, or pedestrians.

            The result must look like a high-end golden showpiece of the vehicle model.

            Absolutely no text, license plates, numbers, brand names, logos, or signage anywhere in the image.
            """
        case .books:
            return """
            Transform the book, magazine, or newspaper into a polished gold object, keeping the cover, spine, and page block shapes intact. Suggest page layering via subtle surface relief and edges, but without any readable content.

            The object must be clearly identifiable as a book-like form made from gold.

            Do NOT show any readable titles, text, or typography.
            Do NOT add posters, labels, or signs with text in the background.

            Absolutely no text, letters, numbers, or logos anywhere in the scene.
            """
        case .store:
            return """
            Pick one hero product on the shelf and turn only that product into a polished gold object, preserving its shape (bottle, box, jar, etc.). Shelves, other products, and store environment remain in their original materials and colors.

            Do NOT turn the entire shelf or aisle into gold.
            Do NOT add new golden items that weren’t there.

            The golden product should pop out clearly as a premium highlight.

            Absolutely no readable text, labels, price tags, or signage anywhere in the scene.
            """
        case .toy:
            return """
            Turn the toy into a polished gold sculpture while keeping its pose, proportions, and signature styling (ears, limbs, eyes, costume shapes). Use gentle surface relief to suggest original textures (plush, plastic, wood), but everything is solid metal.

            Do NOT add children, hands, or any characters interacting with the toy.
            Do NOT clutter the frame with extra toys.

            The toy must remain clearly recognizable, simply reimagined as a gold collectible figurine.

            Absolutely no text, letters, numbers, logos, or printed patterns anywhere in the image.
            """
        case .produce:
           return """
            Recreate the fruit or vegetable as if it had been sculpted entirely from polished gold. Maintain its original shape, curvature, stems, leaves, bumps, or seeds — all expressed through clean metal form and subtle relief.

            Do:
            • keep anatomy and silhouette fully accurate  
            • express surface details through reflection and micro-relief  

            Do NOT:
            • add extra gold objects  
            • slice or cut it open — show it whole and intact  
            • morph it into jewelry or another product type  

            Absolutely no text, letters, numbers, stickers, or labels anywhere in the scene.
            """
        case .general:
            return """
            Transform the object into a polished gold sculpture with refined, clean detailing. Preserve its proportions, silhouette, and key features so it stays fully recognizable.

            Do NOT add separate gold objects or “gold dust” around it.
            Do NOT change the category or class of the object — only the material.

            Absolutely no text, letters, numbers, labels, signage, or logos anywhere in the image.
            """
        case .object:
            return """
            Reimagine the everyday personal or household object as a realistic, solid gold sculpture. Preserve all functional components and exact counts (caps, lids, pumps, bristles, teeth, frames, lenses, zippers, straps, buckles, buttons).

            Transform the object itself; do NOT add separate gold props on or next to it.
            Keep the silhouette and topology unchanged — only the material becomes polished, glossy gold with crisp highlights and soft warm reflections.

            Examples of allowed objects: cup or mug, bottle, comb, toothbrush, eyeglasses, glue stick, cream jar, cosmetic tube, nail-polish bottle, hairspray can, pencil case, pencil, pen, wristwatch, medal, trophy, passport, wallet, bag, keys.

            Absolutely no text, letters, numbers, labels, or logos anywhere in the scene.
            """
        }
    }
}

struct DalleService {
    
    static let apiKey = Environment.get("OPENAI_API_KEY") ?? ""
    
    static func generateImage(for object: String, in environment: String, category: CroissantCategory, on req: Request) async throws -> URL {

        func httpError(_ resp: URLResponse, _ data: Data) -> String {
            let code = (resp as? HTTPURLResponse)?.statusCode ?? -1
            let body = String(data: data, encoding: .utf8) ?? "<non-utf8>"
            return "HTTP \(code): \(body)"
        }

        @discardableResult
        func withRetry<T>(
          _ times: Int = 2,
          delayMs: UInt64 = 400,
          op: @escaping () async throws -> T
        ) async throws -> T {
          var lastError: NSError?
          let attempts = max(1, times)

          for i in 0..<attempts {
            do {
              return try await op()
            } catch {
              lastError = error as NSError
              if i < attempts - 1 {
                try? await Task.sleep(nanoseconds: delayMs * 1_000_000)
              }
            }
          }

          throw lastError ?? NSError(domain: "withRetry", code: -1)
        }

        let canon = canonicalize(object)
        let hints = objectHints(for: canon)
        req.logger.info("🎯 canon=\(canon) | hints=\(hints.isEmpty ? "—" : hints)")

      
        let classGuard = """
        HARD CONSTRAINTS:
        - Do NOT change the object class. Output MUST depict a real \(canon) with the defining parts visible.
        - Output MUST NOT be a generic gold blob without the \(canon)’s silhouette and parts.
        """

        let prompt = """
        Photorealistic image of a polished gold \(canon).
        The object must fully preserve its real-world shape, proportions, and all key parts.
        Only the MATERIAL changes into glossy, highly polished gold metal with warm, clean reflections.
        No stylization, no abstraction, no deformation of the object's form.

        Style: high-end Ferrero New Year commercial, elegant, cinematic, premium.

        Scene:
        - Warm cozy New Year interior — \(environment).
        - A decorated New Year tree MUST be visible in the background (not dominant, softly in depth).
        - Soft golden bokeh lights in the background, but **no haze, no fog, no glowing mist**.
        - A few subtle festive details (tiny lights, pine branches), but the scene must NOT be cluttered.

        Composition:
        - One hero object in the center of the frame, fully visible.
        - Symmetric, filling most of the image but not touching the edges.
        - Front view, ~50mm, macro-like clarity.
        - **Object must be crisp, sharp, clean — no blur on the subject.**
        - Background may be softly blurred, but **only background**, never the object.

        Lighting:
        - Warm rimlight from top-left.
        - Deep blacks behind the object for contrast.
        - Rich warm gold tones.
        - Clean, sharp highlights that describe the form without overexposure.
        - **No atmospheric glow, no bloom, no soft haze around the object.**

        Mood: calm pride, golden holiday warmth.
        Tone: refined luxury, cinematic contrast, controlled reflections.

        No text, letters, numbers, logos, labels, UI elements or icons anywhere.

        \(category.subPrompt)
        \(hints)
        \(classGuard)

        Emphasize:
        - Smooth polished gold surface with subtle micro-details.
        - Crisp specular highlights on edges and curves.
        - Clean separation between object and background.
        - Softly blurred New Year tree in the distance (not foggy, not glowing).
        """


        let payload: [String: Any] = [
            "model": "dall-e-3",
            "prompt": prompt,
            "n": 1,
            "size": "1024x1024",
            "quality": "standard",
            "response_format": "b64_json"
        ]

        var genReq = URLRequest(url: URL(string: "https://api.openai.com/v1/images/generations")!)
        genReq.httpMethod = "POST"
        genReq.addValue("Bearer \(Self.apiKey)", forHTTPHeaderField: "Authorization")
        genReq.addValue("application/json", forHTTPHeaderField: "Content-Type")
        genReq.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (genData, genResp) = try await withRetry {
            try await URLSession.shared.data(for: genReq)
        }
        if let http = genResp as? HTTPURLResponse, http.statusCode != 200 {
            let err = httpError(genResp, genData)
            req.logger.error("❌ DALL·E generation failed: \(err)")
            throw GenerationError.failed(err)
        }

       
        guard
            let json = try? JSONSerialization.jsonObject(with: genData) as? [String: Any],
            let dataArray = json["data"] as? [[String: Any]],
            let first = dataArray.first
        else {
            throw GenerationError.invalidResponse
        }

        var imageData: Data?

        if let b64 = first["b64_json"] as? String, let decoded = Data(base64Encoded: b64) {
            imageData = decoded
            req.logger.info("🧩 Image via b64_json")
        } else if let urlString = first["url"] as? String, let url = URL(string: urlString) {
            var dlReq = URLRequest(url: url)
            dlReq.httpMethod = "GET"
            let (imgData, imgResp) = try await withRetry {
                try await URLSession.shared.data(for: dlReq)
            }
            if let http = imgResp as? HTTPURLResponse, http.statusCode != 200 {
                let err = httpError(imgResp, imgData)
                req.logger.error("❌ Download failed: \(err)")
                throw GenerationError.failed(err)
            }
            imageData = imgData
            req.logger.info("🔗 Image via URL")
        } else {
            throw GenerationError.invalidResponse
        }

        guard let raw = imageData else {
            throw GenerationError.failed("Empty image data")
        }

        // Декод и ресайз. Если ресайз не удался — сохраняем оригинал.
        let original: SwiftGD.Image
        do {
            original = try SwiftGD.Image(data: raw)
        } catch {
            req.logger.error("❌ SwiftGD decode failed: \(error.localizedDescription)")
            throw GenerationError.failed("SwiftGD decode failed: \(error.localizedDescription)")
        }

        let finalImage = original.resizedTo(width: 512, height: 512) ?? original

        // 4) Сохраняем локально, как и раньше, и возвращаем /images/...
        try FileManager.default.createDirectory(
            atPath: req.application.directory.publicDirectory + "images/",
            withIntermediateDirectories: true
        )

        let filename = "gold-\(UUID().uuidString).png"
        let localPath = req.application.directory.publicDirectory + "images/" + filename
        try finalImage.write(to: URL(fileURLWithPath: localPath))

        return URL(string: "/images/\(filename)")!
    }

    enum GenerationError: Swift.Error {
        case failed(String)
        case invalidResponse
    }
}
