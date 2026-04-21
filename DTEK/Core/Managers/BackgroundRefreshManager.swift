//
//  BackgroundRefreshManager.swift
//  DTEK
//
//  Created by Vitaliy on 18.11.2025.
//

import Foundation
import BackgroundTasks

final class BackgroundRefreshManager {
    static let shared = BackgroundRefreshManager()
    
    /// Поменяй на свой bundle id + уникальный id задачи
    private let taskIdentifier = "sova.vitaliy.DTEK.dtekRefresh"
    
    private init() {}
    
    // MARK: - Public API
    
    /// Вызываем один раз при старте приложения (в App / AppDelegate)
    func register() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: taskIdentifier,
            using: nil
        ) { task in
            self.handle(task: task as! BGAppRefreshTask)
        }
    }
    
    /// Планируем выполнение задачи (например, при входе в приложение)
    func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        
        // просим систему не раньше чем через 30 минут
        request.earliestBeginDate = Date(timeIntervalSinceNow: 30 * 60)
        
        do {
            try BGTaskScheduler.shared.submit(request)
            print("[BG] Scheduled refresh task")
        } catch {
            print("[BG] Failed to schedule BGAppRefreshTask:", error)
        }
    }
    
    // MARK: - Handler
    
    private func handle(task: BGAppRefreshTask) {
        // Планируем следующую задачу
        schedule()
        
        // Если система решила прервать задачу (мало времени/энергии)
        task.expirationHandler = {
            // Здесь можно отменить ваши async операции, если они есть
            print("[BG] Task expired")
        }
        
        // Выполняем твою загрузку и сохранение
        Task {
            let success = await self.performDataSync()
            task.setTaskCompleted(success: success)
        }
    }
    
    // MARK: - Твой код загрузки
    
    /// Здесь ты вызываешь свой парсер / сеть / сохранение
    private func performDataSync() async -> Bool {
        print("[BG] Start sync…")
        
        let success = await DTEKSyncService.shared.fetchCompareAndStore()
        
        print("[BG] Sync result:", success)
        return success
    }
}
