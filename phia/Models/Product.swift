import Foundation
import SwiftUI

struct Product: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let brand: String
    let price: Double
    let currency: String
    let imageURL: String
    let source: String?

    var formattedPrice: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: price)) ?? String(format: "$%.2f", price)
    }

    var imageURLValue: URL? {
        URL(string: imageURL)
    }

    /// Soft placeholder tint while the CDN image streams in.
    var imagePlaceholderColor: Color {
        let hash = abs(id.hashValue)
        let hue = Double(hash % 360) / 360.0
        return Color(hue: hue, saturation: 0.06, brightness: 0.95)
    }
}
