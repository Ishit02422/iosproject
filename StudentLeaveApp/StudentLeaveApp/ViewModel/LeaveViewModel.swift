//
//  LeaveViewModel.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//

import Foundation
import CoreData
import SwiftUI
import UserNotifications

/// ViewModel that encapsulates all Leave logic, Core Data operations,
/// semester computations, search, and notification scheduling.
final class LeaveViewModel: ObservableObject {
    private let context: NSManagedObjectContext

    // MARK: - Published values for UI
    @Published var leaves: [LeaveRequest] = []
    @Published var searchText: String = ""
    @Published var toastMessage: String? = nil
    @Published var showToast: Bool = false

    // Semester properties
    /// Default semester start: first day of current month.
    /// You can change this logic to use a saved/custom start date.
    @Published var semesterStart: Date
    @Published var semesterEnd: Date

    // Calendar and totals
    private let calendar = Calendar.current

    // MARK: - Initialization
    init(context: NSManagedObjectContext) {
        self.context = context

        // default semester: from first day of current month for 6 months
        let now = Date()
        let comps = calendar.dateComponents([.year, .month], from: now)
        let start = calendar.date(from: comps) ?? now
        self.semesterStart = start
        self.semesterEnd = calendar.date(byAdding: .month, value: 6, to: start)?.addingTimeInterval(-1) ?? now

        // initial fetch
        fetchLeaves()
    }

    // MARK: - Core Data fetch with optional search
    func fetchLeaves() {
        let req: NSFetchRequest<LeaveRequest> = LeaveRequest.fetchRequest()
        // sort by startDate descending
        req.sortDescriptors = [NSSortDescriptor(key: "startDate", ascending: false)]

        // if search text available, filter
        if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            let txt = searchText.lowercased()
            // search in reasonType, reason, otherReason, note
            let pred1 = NSPredicate(format: "reasonType CONTAINS[cd] %@", txt)
            let pred2 = NSPredicate(format: "reason CONTAINS[cd] %@", txt)
            let pred3 = NSPredicate(format: "otherReason CONTAINS[cd] %@", txt)
            let pred4 = NSPredicate(format: "note CONTAINS[cd] %@", txt)
            req.predicate = NSCompoundPredicate(orPredicateWithSubpredicates: [pred1, pred2, pred3, pred4])
        }

        do {
            let results = try context.fetch(req)
            DispatchQueue.main.async {
                self.leaves = results
            }
        } catch {
            print("Failed to fetch leaves: \(error)")
            self.leaves = []
        }
    }

    // MARK: - Add Leave
    func addLeave(reasonType: ReasonType,
                  reason: String?,
                  otherReason: String?,
                  note: String?,
                  startDate: Date,
                  endDate: Date) -> Result<Void, LeaveValidationError> {
        // Validate
        if let validationError = validateLeaveDates(startDate: startDate, endDate: endDate) {
            return .failure(validationError)
        }

        let days = calculateInclusiveDays(from: startDate, to: endDate)
        // check semester remaining
        let remaining = remainingSemesterDays()
        if days > remaining {
            return .failure(.exceedsRemainingSemesterDays(available: remaining))
        }

        // create
        _ = LeaveRequest.create(in: context,
                                reasonType: reasonType.rawValue,
                                reason: reason,
                                otherReason: otherReason,
                                note: note,
                                startDate: startDate,
                                endDate: endDate,
                                leaveDays: Int16(days))
        saveContext()
        fetchLeaves()
        showToast(message: "Leave added")
        scheduleNotificationForLeave(startDate: startDate, id: UUID()) // we'll schedule reminder; id not stored here

        return .success(())
    }

    // MARK: - Update Leave
    func updateLeave(_ leave: LeaveRequest,
                     reasonType: ReasonType,
                     reason: String?,
                     otherReason: String?,
                     note: String?,
                     startDate: Date,
                     endDate: Date) -> Result<Void, LeaveValidationError> {
        // Validate
        if let validationError = validateLeaveDates(startDate: startDate, endDate: endDate) {
            return .failure(validationError)
        }
        let days = calculateInclusiveDays(from: startDate, to: endDate)
        let remainingExcludingThis = remainingSemesterDays(excluding: leave)
        if days > remainingExcludingThis {
            return .failure(.exceedsRemainingSemesterDays(available: remainingExcludingThis))
        }

        // mutate the managed object
        leave.reasonType = reasonType.rawValue
        leave.reason = reason
        leave.otherReason = otherReason
        leave.note = note
        leave.startDate = startDate
        leave.endDate = endDate
        leave.leaveDays = Int16(days)

        saveContext()
        fetchLeaves()
        showToast(message: "Leave updated")
        // schedule notification: remove old then add new
        cancelNotifications(for: leave)
        scheduleNotificationForLeave(startDate: startDate, id: leave.safeID)
        return .success(())
    }

    // MARK: - Delete Leave
    func deleteLeave(_ leave: LeaveRequest) {
        cancelNotifications(for: leave)
        context.delete(leave)
        saveContext()
        fetchLeaves()
        showToast(message: "Leave deleted")
    }

    // MARK: - Validations
    enum LeaveValidationError: LocalizedError {
        case startDateInPast
        case endBeforeStart
        case exceedsSemesterRange(semesterStart: Date, semesterEnd: Date)
        case exceedsRemainingSemesterDays(available: Int)

        var errorDescription: String? {
            switch self {
            case .startDateInPast: return "Start date cannot be in the past."
            case .endBeforeStart: return "End date must be same or after start date."
            case .exceedsSemesterRange(let s, let e):
                let df = DateFormatter()
                df.dateStyle = .medium
                return "Leave must fall within the semester: \(df.string(from: s)) — \(df.string(from: e))."
            case .exceedsRemainingSemesterDays(let available):
                return "Leave duration exceeds remaining semester days (\(available) days left)."
            }
        }
    }

    func validateLeaveDates(startDate: Date, endDate: Date) -> LeaveValidationError? {
        let today = calendar.startOfDay(for: Date())
        let s = calendar.startOfDay(for: startDate)
        let e = calendar.startOfDay(for: endDate)

        if s < today {
            return .startDateInPast
        }
        if e < s {
            return .endBeforeStart
        }
        // ensure within semester window
        let semStart = calendar.startOfDay(for: semesterStart)
        let semEnd = calendar.startOfDay(for: semesterEnd)
        if s < semStart || e > semEnd {
            return .exceedsSemesterRange(semesterStart: semStart, semesterEnd: semEnd)
        }
        return nil
    }

    // MARK: - Semester calculations
    /// Total days in semester (inclusive)
    func totalSemesterDays() -> Int {
        return calculateInclusiveDays(from: semesterStart, to: semesterEnd)
    }

    /// Sum leave days from existing leaves (all)
    func totalLeaveDays() -> Int {
        leaves.reduce(0) { $0 + Int($1.leaveDays) }
    }

    /// Remaining days in semester after all leaves (treating non-leave as present)
    func remainingSemesterDays() -> Int {
        max(0, totalSemesterDays() - totalLeaveDays())
    }

    /// Overload to exclude a particular leave (useful when editing)
    func remainingSemesterDays(excluding leave: LeaveRequest) -> Int {
        let excluded = leaves.reduce(0) { $0 + Int($1.leaveDays) } - Int(leave.leaveDays)
        return max(0, totalSemesterDays() - excluded)
    }

    /// Present days = days not on leave (assumption: all non-leave days are present)
    func presentDays() -> Int {
        max(0, totalSemesterDays() - totalLeaveDays())
    }

    /// Absent days = 0, because there's no separate absent marking in current version.
    /// (If you later add absent marking, adjust this calculation)
    func absentDays() -> Int {
        0
    }

    // Percentages
    func presentPercentage() -> Double {
        let total = Double(totalSemesterDays())
        guard total > 0 else { return 0 }
        return Double(presentDays()) / total * 100.0
    }

    func leavePercentage() -> Double {
        let total = Double(totalSemesterDays())
        guard total > 0 else { return 0 }
        return Double(totalLeaveDays()) / total * 100.0
    }

    func absentPercentage() -> Double {
        let total = Double(totalSemesterDays())
        guard total > 0 else { return 0 }
        return Double(absentDays()) / total * 100.0
    }

    // helper
    private func calculateInclusiveDays(from: Date, to: Date) -> Int {
        let start = calendar.startOfDay(for: from)
        let end = calendar.startOfDay(for: to)
        let comps = calendar.dateComponents([.day], from: start, to: end)
        return (comps.day ?? 0) + 1
    }

    // MARK: - Notification handling (legacy UNUserNotificationCenter)
    func requestNotificationAuthorization() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error = error {
                print("Notification auth error: \(error)")
            } else {
                print("Notification granted: \(granted)")
            }
        }
    }

    private func scheduleNotificationForLeave(startDate: Date, id: UUID) {
        // schedule a notification 1 day before startDate at 9:00 AM local time (or immediate if next day)
        let center = UNUserNotificationCenter.current()

        var notifyDate = Calendar.current.date(byAdding: .day, value: -1, to: startDate) ?? startDate
        // set time to 9:00 AM
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: notifyDate)
        comps.hour = 9
        comps.minute = 0
        if let final = Calendar.current.date(from: comps) {
            notifyDate = final
        }

        // If notification date is in the past, don't schedule
        if notifyDate < Date() {
            return
        }

        // content
        let content = UNMutableNotificationContent()
        content.title = "Reminder"
        content.body = "Reminder: Your leave starts tomorrow."
        content.sound = .default

        let triggerDate = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: notifyDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDate, repeats: false)

        let request = UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger)
        center.add(request) { error in
            if let error = error {
                print("Failed to schedule notification: \(error)")
            }
        }
    }

    private func cancelNotifications(for leave: LeaveRequest) {
        let center = UNUserNotificationCenter.current()
        if let id = leave.id?.uuidString {
            center.removePendingNotificationRequests(withIdentifiers: [id])
        }
    }

    // MARK: - Helpers
    private func saveContext() {
        do {
            if context.hasChanges {
                try context.save()
            }
        } catch {
            print("Failed to save context: \(error)")
        }
    }

    private func showToast(message: String) {
        DispatchQueue.main.async {
            self.toastMessage = message
            self.showToast = true
            // auto-hide after 2 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                self.showToast = false
            }
        }
    }

    // Expose a small API to schedule notification for a managed leave (useful if you need)
    func scheduleNotificationForManagedLeave(_ leave: LeaveRequest) {
        if let id = leave.id {
            scheduleNotificationForLeave(startDate: leave.startDate ?? Date(), id: id)
        }
    }
}
