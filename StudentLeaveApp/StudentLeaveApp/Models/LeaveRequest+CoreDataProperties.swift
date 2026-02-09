//
//  LeaveRequest+CoreDataProperties.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//

import Foundation
import CoreData

extension LeaveRequest {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<LeaveRequest> {
        return NSFetchRequest<LeaveRequest>(entityName: "LeaveRequest")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var reasonType: String?
    @NSManaged public var reason: String?
    @NSManaged public var otherReason: String?
    @NSManaged public var note: String?
    @NSManaged public var startDate: Date?
    @NSManaged public var endDate: Date?
    @NSManaged public var leaveDays: Int16
}

