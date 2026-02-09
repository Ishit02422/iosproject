//
//  MainTabView.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var vm: LeaveViewModel

    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }

            LeaveListView()
                .tabItem {
                    Label("Leaves", systemImage: "list.bullet")
                }
        }
    }
}
