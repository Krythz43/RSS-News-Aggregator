//
//  NewsFeedViewModel.swift
//  NewsAggregator
//

import Foundation
import Combine

@MainActor
final class NewsFeedViewModel: ObservableObject {
    @Published private(set) var articles: [Article] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isTranslating = false
    @Published private(set) var errors: [RSSFeedService.FeedError] = []
    @Published private(set) var translationErrors: [Error] = []
    @Published var showingErrors = false

    private let feedService = RSSFeedService()

    // Translation service - injected for testability
    private var translationService: (any TranslationServiceProtocol)?

    var hasErrors: Bool {
        !errors.isEmpty
    }

    var hasTranslationErrors: Bool {
        !translationErrors.isEmpty
    }

    var errorSummary: String {
        if errors.isEmpty {
            return ""
        }
        let count = errors.count
        let sourceCount = NewsSource.allSources.count
        return "\(count) of \(sourceCount) feeds failed to load"
    }

    var errorDetails: String {
        errors.map { $0.localizedDescription }.joined(separator: "\n")
    }

    var translationErrorDetails: String {
        translationErrors.map { $0.localizedDescription }.joined(separator: "\n")
    }

    /// Current loading status message
    var statusMessage: String {
        if isLoading {
            return "Fetching feeds..."
        } else if isTranslating {
            return "Translating articles..."
        }
        return ""
    }

    /// Configure the translation service (call from view with proper service)
    func configure(translationService: any TranslationServiceProtocol) {
        self.translationService = translationService
    }

    func loadFeeds() async {
        isLoading = true
        errors = []
        translationErrors = []

        // Fetch all feeds
        let result = await feedService.fetchAllFeeds()
        errors = result.errors

        // Translate non-English articles if translation service is available
        isLoading = false

        let processed: [Article]
        if let translationService = translationService {
            isTranslating = true
            processed = await translateArticles(result.articles, using: translationService)
            isTranslating = false
        } else {
            processed = result.articles
        }

        // Cluster cross-source duplicates so the same story doesn't appear N times.
        // Done after translation so Hindi titles can match their English counterparts.
        articles = ArticleDeduplicator.deduplicate(processed)

        if hasErrors && articles.isEmpty {
            showingErrors = true
        }
    }

    /// Translate articles that are not in English
    private func translateArticles(_ articles: [Article], using service: any TranslationServiceProtocol) async -> [Article] {
        // Group articles by language
        var articlesByLanguage: [LanguageCode: [Article]] = [:]
        for article in articles {
            articlesByLanguage[article.language, default: []].append(article)
        }

        var translatedArticles: [Article] = []

        // Process each language group
        for (language, languageArticles) in articlesByLanguage {
            if language == .english {
                // No translation needed
                translatedArticles.append(contentsOf: languageArticles)
            } else if service.canTranslate(from: language) {
                // Attempt translation
                do {
                    let translated = try await service.translateArticles(languageArticles, from: language)
                    translatedArticles.append(contentsOf: translated)
                } catch {
                    // On translation failure, keep original articles
                    translationErrors.append(error)
                    translatedArticles.append(contentsOf: languageArticles)
                }
            } else {
                // No provider for this language, keep original
                translatedArticles.append(contentsOf: languageArticles)
            }
        }

        return translatedArticles
    }
}
