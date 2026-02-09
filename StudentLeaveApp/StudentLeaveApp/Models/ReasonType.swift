//
//   ReasonType.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//

import Foundation

/// ReasonType enum to drive the dropdown and chart
enum ReasonType: String, CaseIterable, Identifiable {
    case medical = "Medical"
    case emergency = "Emergency"
    case personal = "Personal"
    case other = "Other"

    var id: String { rawValue }

    /// color hex-like values for chart slices (we'll use Color inside SwiftUI view)
    var displayName: String {
        rawValue
    }
}
