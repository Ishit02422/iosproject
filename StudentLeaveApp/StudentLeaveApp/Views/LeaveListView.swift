//
//  LeaveListView.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//
import SwiftUI

struct LeaveListView: View {
    @EnvironmentObject var vm: LeaveViewModel
    @Environment(\.managedObjectContext) private var context

    var body: some View {
        NavigationView {
            VStack {
                // search bar
                HStack {
                    TextField("Search by reason, type, note...", text: $vm.searchText, onCommit: {
                        vm.fetchLeaves()
                    })
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)

                    Button("Search") {
                        vm.fetchLeaves()
                    }
                    .padding(.trailing)
                }
                .padding(.top, 8)

                List {
                    ForEach(vm.leaves, id: \.safeID) { leave in
                        NavigationLink(destination: LeaveDetailView(leave: leave)) {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(leave.fullReasonText)
                                        .font(.headline)
                                    Text(shortDateRange(leave: leave))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Text("\(leave.leaveDays) d")
                                    .bold()
                            }
                            .padding(.vertical, 8)
                        }
                    }
                    .onDelete(perform: delete)
                }
            }
            .navigationTitle("Leaves")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: ApplyLeaveView()) {
                        Image(systemName: "plus")
                    }
                }
            }
            .overlay(
                Group {
                    if vm.showToast, let msg = vm.toastMessage {
                        ToastView(message: msg)
                            .transition(.move(edge: .top))
                    }
                }
            )
        }
    }

    private func delete(at offsets: IndexSet) {
        let items = offsets.map { vm.leaves[$0] }
        for item in items {
            vm.deleteLeave(item)
        }
    }

    private func shortDateRange(leave: LeaveRequest) -> String {
        let df = DateFormatter()
        df.dateStyle = .short
        let s = leave.startDate ?? Date()
        let e = leave.endDate ?? s
        return "\(df.string(from: s)) - \(df.string(from: e))"
    }
}
