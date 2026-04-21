//
//  DTEKApp.swift
//  DTEK
//
//  Created by Vitaliy on 16.11.2025.
//

import SwiftUI
import UIKit
import UserNotifications

@main
struct DTEKApp: App {
    @Environment(\.scenePhase) private var scenePhase
    
    init() {
        // Регистрируем задачу один раз при старте
        BackgroundRefreshManager.shared.register()
    }
    
    var body: some Scene {
        WindowGroup {
            ShutdownScheduleView()
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                if #available(iOS 17.0, *) {
                    UNUserNotificationCenter.current().setBadgeCount(0) { _ in }
                } else {
                    UIApplication.shared.applicationIconBadgeNumber = 0
                }
                // При входе в приложение планируем фоновое обновление
                BackgroundRefreshManager.shared.schedule()
            }
        }
    }
}
