import Foundation

struct EditorialEdit: Identifiable, Hashable, Codable {
    let id: String
    let title: String
    let itemCount: Int
    let imageURLs: [URL]
}

struct BrandSpotlight: Identifiable, Hashable, Codable {
    enum Badge: Hashable, Codable {
        case hot
        case sale
        case amountOff(Int)

        var label: String {
            switch self {
            case .hot: return "Hot"
            case .sale: return "Sale"
            case .amountOff(let value): return "$\(value) off"
            }
        }

        var systemImage: String {
            switch self {
            case .hot: return "flame.fill"
            case .sale, .amountOff: return "tag.fill"
            }
        }
    }

    let id: String
    let name: String
    let imageURL: URL?
    let badge: Badge?
}
