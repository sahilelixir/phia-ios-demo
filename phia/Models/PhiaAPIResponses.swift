import Foundation

struct PhiaAPIEnvelope<T: Decodable>: Decodable {
    let data: T
    let meta: PhiaPageMeta?
    let requestId: String?
}

struct PhiaPageMeta: Decodable {
    let cursor: String?
    let nextCursor: String?
    let limit: Int
    let total: Int
    let hasMore: Bool
    let sessionId: String?
}

struct PhiaEditorialEditDTO: Decodable {
    let id: String
    let title: String
    let itemCount: Int
    let imageURLs: [String]
}

struct PhiaBrandSpotlightDTO: Decodable {
    let id: String
    let name: String
    let imageURL: String?
    let badge: String?
    let badgeValue: Int?
}

struct PhiaFeedPage {
    let items: [Product]
    let nextCursor: String?
    let hasMore: Bool
    let sessionId: String
}

enum PhiaAPIError: LocalizedError {
    case invalidURL
    case badStatus(Int)
    case decodingFailed
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL."
        case .badStatus(let code):
            return "Server returned status \(code)."
        case .decodingFailed:
            return "Could not read server response."
        case .emptyResponse:
            return "Empty server response."
        }
    }
}

extension PhiaEditorialEditDTO {
    func toModel() -> EditorialEdit {
        EditorialEdit(
            id: id,
            title: title,
            itemCount: itemCount,
            imageURLs: imageURLs.compactMap(URL.init(string:))
        )
    }
}

extension PhiaBrandSpotlightDTO {
    func toModel() -> BrandSpotlight {
        BrandSpotlight(
            id: id,
            name: name,
            imageURL: imageURL.flatMap(URL.init(string:)),
            badge: badgeModel
        )
    }

    private var badgeModel: BrandSpotlight.Badge? {
        switch badge {
        case "hot":
            return .hot
        case "sale":
            return .sale
        case "amountOff":
            return .amountOff(badgeValue ?? 30)
        default:
            return nil
        }
    }
}
