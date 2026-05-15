//
//  Article.swift
//  NewsAggregator
//

import Foundation

struct Article: Identifiable, Hashable {
    let id: UUID
    let title: String
    let description: String
    let link: URL
    let publishedDate: Date
    let source: String
    let imageURL: URL?

    // Translation support
    let originalTitle: String?
    let originalDescription: String?
    let language: LanguageCode
    let isTranslated: Bool

    /// Other sources that published the same story (set by deduplication).
    let relatedSources: [String]

    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        link: URL,
        publishedDate: Date,
        source: String,
        imageURL: URL? = nil,
        originalTitle: String? = nil,
        originalDescription: String? = nil,
        language: LanguageCode = .english,
        isTranslated: Bool = false,
        relatedSources: [String] = []
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.link = link
        self.publishedDate = publishedDate
        self.source = source
        self.imageURL = imageURL
        self.originalTitle = originalTitle
        self.originalDescription = originalDescription
        self.language = language
        self.isTranslated = isTranslated
        self.relatedSources = relatedSources
    }

    func withRelatedSources(_ sources: [String]) -> Article {
        Article(
            id: id,
            title: title,
            description: description,
            link: link,
            publishedDate: publishedDate,
            source: source,
            imageURL: imageURL,
            originalTitle: originalTitle,
            originalDescription: originalDescription,
            language: language,
            isTranslated: isTranslated,
            relatedSources: sources
        )
    }

    var relativeDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: publishedDate, relativeTo: Date())
    }

    /// Returns the display title (translated if available, otherwise original)
    var displayTitle: String {
        title
    }

    /// Returns the display description (translated if available, otherwise original)
    var displayDescription: String {
        description
    }
}
