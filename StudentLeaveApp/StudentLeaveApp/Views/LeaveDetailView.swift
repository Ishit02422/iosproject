//
//  LeaveDetailView.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//

import SwiftUI

struct LeaveDetailView: View {
    @EnvironmentObject var vm: LeaveViewModel
    @Environment(\.managedObjectContext) private var context
    @Environment(\.presentationMode) var presentationMode

    let leave: LeaveRequest
    @State private var showingEdit = false
    @State private var showDeleteAlert = false

    var body: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(leave.fullReasonText)
                    .font(.title2)
                    .bold()
                Text(dateRange())
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Divider()
                if let note = leave.note, !note.isEmpty {
                    Text("Note")
                        .font(.headline)
                    Text(note)
                        .font(.body)
                }
            }
            .padding()

            Spacer()

            HStack {
                Button(role: .destructive) {
                    showDeleteAlert = true
                } label: {
                    Label("Delete", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(UIColor.systemBackground)))
                }

                Button {
                    showingEdit = true
                } label: {
                    Label("Edit", systemImage: "pencil")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(UIColor.secondarySystemBackground)))
                }
            }
            .padding()
        }
        .navigationTitle("Leave Detail")
        .sheet(isPresented: $showingEdit) {
            EditLeaveView(leave: leave)
        }
        .alert(isPresented: $showDeleteAlert) {
            Alert(title: Text("Delete Leave"),
                  message: Text("Are you sure you want to delete this leave?"),
                  primaryButton: .destructive(Text("Delete")) {
                    vm.deleteLeave(leave)
                    presentationMode.wrappedValue.dismiss()
                  },
                  secondaryButton: .cancel())
        }
        .overlay(
            Group {
                if vm.showToast, let msg = vm.toastMessage {
                    ToastView(message: msg)
                }
            }
        )
    }

    func dateRange() -> String {
        let df = DateFormatter()
        df.dateStyle = .medium
        let s = leave.startDate ?? Date()
        let e = leave.endDate ?? s
        return "\(df.string(from: s)) — \(df.string(from: e))"
    }
}
