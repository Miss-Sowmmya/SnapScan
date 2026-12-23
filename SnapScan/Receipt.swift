//
//  Receipt.swift
//  SnapScan
//
//  Created by student on 23/12/26.
//

//import Foundation
import Foundation
import SwiftData

@Model
final class Receipt {
    var id: UUID
    var storeName: String
    var totalAmount: String
    var purchaseDate: Date
    var warrantyMonths: Int
    var rawText: String
    @Attribute(.externalStorage) var imageData: Data?

    init(
        storeName: String,
        totalAmount: String,
        purchaseDate: Date = .now,
        warrantyMonths: Int = 12,
        rawText: String = "",
        imageData: Data? = nil
    ) {
        self.id = UUID()
        self.storeName = storeName
        self.totalAmount = totalAmount
        self.purchaseDate = purchaseDate
        self.warrantyMonths = warrantyMonths
        self.rawText = rawText
        self.imageData = imageData
    }

    var expiryDate: Date {
        Calendar.current.date(byAdding: .month, value: warrantyMonths, to: purchaseDate) ?? purchaseDate
    }

    var daysRemaining: Int {
        let start = Calendar.current.startOfDay(for: .now)
        let end = Calendar.current.startOfDay(for: expiryDate)
        return Calendar.current.dateComponents([.day], from: start, to: end).day ?? 0
    }
}
