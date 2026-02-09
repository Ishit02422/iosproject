//
//  ApplyLeaveView.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//
import SwiftUI

struct ApplyLeaveView: View {
    @EnvironmentObject var vm: LeaveViewModel
    @Environment(\.presentationMode) var presentationMode

    // form fields
    @State private var selectedReason: ReasonType = .medical
    @State private var reasonText: String = ""
    @State private var otherReasonText: String = ""
    @State private var note: String = ""
    @State private var startDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var endDate: Date = Calendar.current.startOfDay(for: Date())

    @State private var showValidationAlert = false
    @State private var validationMessage = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Reason")) {
                    Picker("Reason Type", selection: $selectedReason) {
                        ForEach(ReasonType.allCases) { r in
                            Text(r.displayName).tag(r)
                        }
                    }
                    .pickerStyle(.menu)

                    if selectedReason == .other {
                        TextField("Specify other reason", text: $otherReasonText)
                    }

                    TextField("Short reason (optional)", text: $reasonText)
                    TextField("Note (optional)", text: $note)
                }

                Section(header: Text("Dates")) {
                    DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                    DatePicker("End Date", selection: $endDate, in: startDate..., displayedComponents: .date)
                        .datePickerStyle(.compact)

                    HStack {
                        Text("Leave Days")
                        Spacer()
                        Text("\(calculateDays())")
                    }
                }

                Section {
                    Button("Apply Leave") {
                        applyLeave()
                    }
                }
            }
            .navigationTitle("Apply Leave")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { presentationMode.wrappedValue.dismiss() }
                }
            }
            .alert(isPresented: $showValidationAlert) {
                Alert(title: Text("Validation"), message: Text(validationMessage), dismissButton: .default(Text("OK")))
            }
            .onAppear {
                // ensure startDate not earlier than today
                let today = Calendar.current.startOfDay(for: Date())
                if startDate < today { startDate = today }
                if endDate < startDate { endDate = startDate }
            }
        }
    }

    // compute inclusive days
    private func calculateDays() -> Int {
        let cal = Calendar.current
        let s = cal.startOfDay(for: startDate)
        let e = cal.startOfDay(for: endDate)
        let comps = cal.dateComponents([.day], from: s, to: e)
        return (comps.day ?? 0) + 1
    }

    private func applyLeave() {
        // validations
        if let v = vm.validateLeaveDates(startDate: startDate, endDate: endDate) {
            validationMessage = v.localizedDescription
            showValidationAlert = true
            return
        }

        let days = calculateDays()
        let remaining = vm.remainingSemesterDays()
        if days > remaining {
            validationMessage = LeaveViewModel.LeaveValidationError.exceedsRemainingSemesterDays(available: remaining).localizedDescription ?? "Exceeds remaining days"
            showValidationAlert = true
            return
        }

        // create
        let res = vm.addLeave(reasonType: selectedReason,
                              reason: reasonText.isEmpty ? nil : reasonText,
                              otherReason: otherReasonText.isEmpty ? nil : otherReasonText,
                              note: note.isEmpty ? nil : note,
                              startDate: startDate,
                              endDate: endDate)
        switch res {
        case .success:
            presentationMode.wrappedValue.dismiss()
        case .failure(let err):
            validationMessage = err.localizedDescription
            showValidationAlert = true
        }
    }
}
