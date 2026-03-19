//
//  NewsSource.swift
//  NewsAggregator
//

import Foundation

struct NewsSource: Identifiable {
    let id: UUID
    let name: String
    let url: URL
    let category: Category
    let language: LanguageCode

    enum Category: String, CaseIterable {
        case government
        case mainstream
        case business
        case analysis
    }

    /// Convenience initializer with default English language
    init(id: UUID = UUID(), name: String, url: URL, category: Category, language: LanguageCode = .english) {
        self.id = id
        self.name = name
        self.url = url
        self.category = category
        self.language = language
    }

    /// Whether this source requires translation
    var requiresTranslation: Bool {
        language != .english
    }

    // MARK: - English Sources
    static let englishSources: [NewsSource] = [
        NewsSource(
            name: "PIB",
            url: URL(string: "https://pib.gov.in/RssMain.aspx?ModId=6&Lang=1&Regid=3")!,
            category: .government
        ),
        NewsSource(
            name: "Google News",
            url: URL(string: "https://news.google.com/news/rss/headlines/section/topic/NATION.en_in/India")!,
            category: .mainstream
        ),
        NewsSource(
            name: "NDTV",
            url: URL(string: "https://www.ndtv.com/rss")!,
            category: .mainstream
        ),
        NewsSource(
            name: "Times of India",
            url: URL(string: "http://timesofindia.indiatimes.com/rssfeedstopstories.cms")!,
            category: .mainstream
        ),
        NewsSource(
            name: "Mint",
            url: URL(string: "https://www.livemint.com/rss/news")!,
            category: .business
        ),
        NewsSource(
            name: "Economist Asia",
            url: URL(string: "https://www.economist.com/asia/rss.xml")!,
            category: .analysis
        ),
        NewsSource(
            name: "Forbes India",
            url: URL(string: "https://www.forbesindia.com/rssfeed/rss_all.xml")!,
            category: .business
        ),
        NewsSource(
            name: "Firstpost",
            url: URL(string: "https://www.firstpost.com/rss/india.xml")!,
            category: .mainstream
        )
    ]

    // MARK: - Hindi Sources (will be translated to English)
    static let hindiSources: [NewsSource] = [
        NewsSource(
            name: "Amar Ujala",
            url: URL(string: "https://www.amarujala.com/rss/breaking-news.xml")!,
            category: .mainstream,
            language: .hindi
        ),
        NewsSource(
            name: "Navbharat Times",
            url: URL(string: "https://navbharattimes.indiatimes.com/rssfeedstopstories.cms")!,
            category: .mainstream,
            language: .hindi
        ),
        NewsSource(
            name: "Dainik Bhaskar",
            url: URL(string: "https://www.bhaskar.com/rss-feed/1053")!,
            category: .mainstream,
            language: .hindi
        ),
        NewsSource(
            name: "Google News Hindi",
            url: URL(string: "https://news.google.com/rss?hl=hi&gl=IN&ceid=IN:hi")!,
            category: .mainstream,
            language: .hindi
        )
    ]

    // MARK: - All Sources Combined
    static let allSources: [NewsSource] = englishSources + hindiSources
}
