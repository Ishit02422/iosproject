//
//  LeaveRequest+Helpers.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//

import Foundation
import CoreData
import SwiftUI

// NOTE: Xcode may generate a LeaveRequest NSManagedObject subclass automatically.
// This file provides convenience computed properties and a safe initializer.

extension LeaveRequest {
    // computed property for duration in days (inclusive)
    var durationDays: Int {
        // Ensure start & end exist
        let start = self.startDate ?? Date()
        let end = self.endDate ?? start
        let cal = Calendar.current
        let comps = cal.dateComponents([.day], from: cal.startOfDay(for: start), to: cal.startOfDay(for: end))
        return (comps.day ?? 0) + 1
    }

    // readable reason text (handles otherReason)
    var fullReasonText: String {
        if let rt = self.reasonType {
            if rt == ReasonType.other.rawValue {
                if let o = otherReason, !o.trimmingCharacters(in: .whitespaces).isEmpty {
                    return o
                }
            }
            return rt
        }
        return self.reason ?? ""
    }

    // safe id
    var safeID: UUID {
        id ?? UUID()
    }

    // convenience creation
    static func create(in context: NSManagedObjectContext,
                       reasonType: String,
                       reason: String?,
                       otherReason: String?,
                       note: String?,
                       startDate: Date,
                       endDate: Date,
                       leaveDays: Int16) -> LeaveRequest {
        let req = LeaveRequest(context: context)
        req.id = UUID()
        req.reasonType = reasonType
        req.reason = reason
        req.otherReason = otherReason
        req.note = note
        req.startDate = startDate
        req.endDate = endDate
        req.leaveDays = leaveDays
        return req
    }
}
