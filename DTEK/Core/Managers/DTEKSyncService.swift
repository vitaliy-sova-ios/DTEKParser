//
//  DTEKSyncService.swift
//  DTEK
//
//  Created by Vitaliy on 18.11.2025.
//

import UIKit
import UserNotifications

final class DTEKSyncService {
    static let shared = DTEKSyncService()
    
    private let parser = Parser()

    /// Загружает данные, сравнивает, сохраняет, обновляет бейдж
    func fetchCompareAndStore() async -> Bool {
        do {
            let result = try await parser.getDTEKData()

            guard
                let today = result.today,
                let tomorrow = result.tomorrow
            else { return false }

            let newData = DTEKResult(today: today, tomorrow: tomorrow)
            let oldData = DTEKStorage.shared.load()

            // Сравниваем
            if newData != oldData {
                // если поменялось → ставим бейдж
                await MainActor.run {
                    if #available(iOS 17.0, *) {
                        UNUserNotificationCenter.current().setBadgeCount(1) { _ in }
                    } else {
                        UIApplication.shared.applicationIconBadgeNumber = 1
                    }
                }
                
                // Показываем локальное уведомление сразу
                await showImmediateLocalNotification(
                    title: "График отключений обновлён",
                    body: "Появились изменения в расписании на сегодня/завтра.",
                    badge: 1
                )
            }

            // сохраняем новое значение
            DTEKStorage.shared.save(newData)

            return true
        } catch {
            print("[DTEK] Error:", error)
            return false
        }
    }
    
    /// Запрашивает разрешение (при необходимости) и сразу показывает локальное уведомление
    /// - Parameters:
    ///   - title: Заголовок уведомления
    ///   - body: Текст уведомления
    ///   - badge: Число для бейджа (опционально)
    func showImmediateLocalNotification(title: String, body: String, badge: NSNumber? = nil) async {
        let center = UNUserNotificationCenter.current()
        
        // Проверяем текущий статус авторизации
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined:
            // Запрашиваем разрешение один раз
            do {
                let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
                if !granted {
                    print("[Notify] Permission not granted")
                    return
                }
            } catch {
                print("[Notify] requestAuthorization error:", error)
                return
            }
        case .denied:
            print("[Notify] Permission denied")
            return
        case .authorized, .provisional, .ephemeral:
            break
        @unknown default:
            break
        }
        
        // Формируем контент
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        if let badge {
            if #available(iOS 17.0, *) {
                // Badge будет установлен системой при доставке уведомления,
                // а также можно продублировать через setBadgeCount для мгновенного обновления
                content.badge = badge
                center.setBadgeCount(badge.intValue) { _ in }
            } else {
                content.badge = badge
                await MainActor.run {
                    UIApplication.shared.applicationIconBadgeNumber = badge.intValue
                }
            }
        }
        
        // Триггер без задержки
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString,
                                            content: content,
                                            trigger: trigger)
        do {
            try await center.add(request)
        } catch {
            print("[Notify] add request error:", error)
        }
    }
}
