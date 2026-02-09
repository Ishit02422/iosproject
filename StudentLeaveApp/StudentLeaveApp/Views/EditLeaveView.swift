//
//  EditLeaveView.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//
import SwiftUI

struct EditLeaveView: View {
    @EnvironmentObject var vm: LeaveViewModel
    @Environment(\.presentationMode) var presentationMode

    @ObservedObject var leave: LeaveRequest

    @State private var selectedReason: ReasonType = .medical
    @State private var reasonText: String = ""
    @State private var otherReasonText: String = ""
    @State private var note: String = ""
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date()

    @State private var showValidationAlert = false
    @State private var validationMessage = ""

    init(leave: LeaveRequest) {
        self.leave = leave
        // initial values are set in onAppear because @State can't be set here reliably
    }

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
                    Button("Save Changes") {
                        saveChanges()
                    }
                }
            }
            .navigationTitle("Edit Leave")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { presentationMode.wrappedValue.dismiss() }
                }
            }
            .onAppear {
                // populate state from leave
                selectedReason = ReasonType(rawValue: leave.reasonType ?? ReasonType.other.rawValue) ?? .other
                reasonText = leave.reason ?? ""
                otherReasonText = leave.otherReason ?? ""
                note = leave.note ?? ""
                startDate = leave.startDate ?? Date()
                endDate = leave.endDate ?? Date()
            }
            .alert(isPresented: $showValidationAlert) {
                Alert(title: Text("Validation"), message: Text(validationMessage), dismissButton: .default(Text("OK")))
            }
        }
    }

    private func calculateDays() -> Int {
        let cal = Calendar.current
        let s = cal.startOfDay(for: startDate)
        let e = cal.startOfDay(for: endDate)
        let comps = cal.dateComponents([.day], from: s, to: e)
        return (comps.day ?? 0) + 1
    }

    private func saveChanges() {
        // validation via vm
        if let v = vm.validateLeaveDates(startDate: startDate, endDate: endDate) {
            validationMessage = v.localizedDescription
            showValidationAlert = true
            return
        }

        let result = vm.updateLeave(leave,
                                    reasonType: selectedReason,
                                    reason: reasonText.isEmpty ? nil : reasonText,
                                    otherReason: otherReasonText.isEmpty ? nil : otherReasonText,
                                    note: note.isEmpty ? nil : note,
                                    startDate: startDate,
                                    endDate: endDate)
        switch result {
        case .success:
            presentationMode.wrappedValue.dismiss()
        case .failure(let err):
            validationMessage = err.localizedDescription
            showValidationAlert = true
        }
    }
}
