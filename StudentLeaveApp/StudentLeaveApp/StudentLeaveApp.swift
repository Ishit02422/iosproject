//
//  StudentLeaveAppApp.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//
import SwiftUI

@main
struct StudentLeaveApp: App {
    // Use our Persistence controller
    let persistenceController = PersistenceController.shared
    @StateObject private var vm = LeaveViewModel(context: PersistenceController.shared.container.viewContext)

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(vm)
                .onAppear {
                    // Request notification authorization on first launch
                    vm.requestNotificationAuthorization()
                }
        }
    }
}
