//
//  DashboardView.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//

import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var vm: LeaveViewModel

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    // Top summary cards
                    HStack(spacing: 12) {
                        LeaveCardView(title: "Leave Days", value: "\(vm.totalLeaveDays())")
                        LeaveCardView(title: "Remaining Days", value: "\(vm.remainingSemesterDays())")
                    }
                    .padding(.horizontal)

                    // Dashboard Overview
                    VStack(spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Total Semester Days")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text("\(vm.totalSemesterDays())")
                                    .font(.title2)
                                    .bold()
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 6) {
                                Text("Present")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text("\(vm.presentDays())")
                                    .font(.title2)
                                    .bold()
                            }
                        }
                        .padding(.horizontal)

                        HStack {
                            VStack(alignment: .leading) {
                                Text("Leave: \(vm.totalLeaveDays()) (\(String(format: "%.1f", vm.leavePercentage()))%)")
                                    .font(.subheadline)
                                Text("Absent: \(vm.absentDays()) (\(String(format: "%.1f", vm.absentPercentage()))%)")
                                    .font(.subheadline)
                                Text("Present: \(String(format: "%.1f", vm.presentPercentage()))%")
                                    .font(.subheadline)
                            }
                            Spacer()
                            CustomPieChart(data: pieChartData())
                                .frame(width: 160, height: 160)
                        }
                        .padding()
                    }
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(UIColor.secondarySystemBackground)))
                    .padding(.horizontal)

                    // Latest 3 leaves
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Latest Leaves")
                            .font(.headline)
                            .padding(.horizontal)
                        ForEach(vm.leaves.prefix(3), id: \.safeID) { leave in
                            NavigationLink(destination: LeaveDetailView(leave: leave)) {
                                LeaveCardRow(leave: leave)
                                    .padding(.horizontal)
                            }
                        }
                        if vm.leaves.isEmpty {
                            Text("No leaves yet")
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                        }
                    }

                    Spacer()
                }
                .padding(.top)
            }
            .navigationTitle("Dashboard")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: ApplyLeaveView()) {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .overlay(
                // Toast overlay
                Group {
                    if vm.showToast, let message = vm.toastMessage {
                        ToastView(message: message)
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .zIndex(1)
                    }
                }
            )
        }
    }

    // construct pie chart data
    private func pieChartData() -> [CustomPieChart.SliceData] {
        // group by reasonType
        var counts: [String: Double] = [:]
        for reason in ReasonType.allCases {
            counts[reason.rawValue] = 0
        }
        for l in vm.leaves {
            let rt = l.reasonType ?? ReasonType.other.rawValue
            counts[rt, default: 0] += Double(l.leaveDays)
        }
        // convert to slice data
        var slices: [CustomPieChart.SliceData] = []
        for reason in ReasonType.allCases {
            let val = counts[reason.rawValue] ?? 0
            slices.append(CustomPieChart.SliceData(label: reason.rawValue, value: val))
        }
        return slices
    }
}

// small row view
struct LeaveCardRow: View {
    var leave: LeaveRequest

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(leave.fullReasonText)
                    .font(.headline)
                Text(dateRangeText())
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Text("\(leave.leaveDays) d")
                .bold()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(UIColor.systemBackground)))
        .shadow(color: Color.black.opacity(0.03), radius: 1, x: 0, y: 1)
    }

    func dateRangeText() -> String {
        let df = DateFormatter()
        df.dateStyle = .medium
        let s = leave.startDate ?? Date()
        let e = leave.endDate ?? s
        return "\(df.string(from: s)) — \(df.string(from: e))"
    }
}
