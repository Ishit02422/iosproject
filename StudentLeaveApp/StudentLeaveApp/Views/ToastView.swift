//
//  ToastView.swift
//  StudentLeaveApp
//
//  Created by BMIIT on 04/12/25.
//
import SwiftUI

struct ToastView: View {
    let message: String

    var body: some View {
        VStack {
            HStack {
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                Spacer()
            }
            .background(Color.black.opacity(0.85))
            .cornerRadius(8)
            .padding(.horizontal, 16)
            Spacer()
        }
        .padding(.top, 8)
        .animation(.easeInOut, value: UUID())
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}
