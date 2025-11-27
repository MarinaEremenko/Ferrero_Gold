//
//  File.swift
//  CroissantServer
//
//  Created by Marina Eremenko on 16.07.2025.
//
//
//import Foundation
//import Vapor
//
//actor TaskStorage {
//    static let shared = TaskStorage()
//
//    struct TaskInfo {
//        var status: String         // "pending", "done", "forbidden"
//        var object: String?
//        var url: String?
//    }
//
//    private var tasks: [String: TaskInfo] = [:]
//
//    func create(taskId: String) {
//        tasks[taskId] = .init(status: "pending")
//    }
//
//    func update(taskId: String, status: String, object: String? = nil, url: String? = nil) {
//        tasks[taskId] = .init(status: status, object: object, url: url)
//    }
//
//    func get(taskId: String) -> TaskInfo? {
//        return tasks[taskId]
//    }
//}
