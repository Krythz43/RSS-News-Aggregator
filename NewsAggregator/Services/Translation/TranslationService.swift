//
//  TranslationService.swift
//  NewsAggregator
//

import Foundation
import SwiftUI
import Combine

// MARK: - Translation Service Protocol
/// Protocol for translation services - enables dependency injection and testability
protocol TranslationServiceProtocol {
    var targetLanguage: LanguageCode { get }
    func canTranslate(from source: LanguageCode) -> Bool
    func translateArticles(_ articles: [Article], from source: LanguageCode) async throws -> [Article]
}

// MARK: - Translation Service (iOS 18.0+)
/// Coordinates translation across multiple providers
/// Uses MVVM-compatible design with SwiftUI integration for Apple Translation
@available(iOS 18.0, macOS 15.0, *)
@MainActor
final class TranslationService: ObservableObject, TranslationServiceProtocol {
    /// Shared instance
    static let shared = TranslationService()

    /// The Apple translation provider (requires SwiftUI view attachment)
    @Published private(set) var appleProvider: AppleTranslationProvider

    /// Additional providers that don't require SwiftUI (future: IndicTrans2, Google, etc.)
    private var additionalProviders: [TranslationProvider] = []

    /// Target language for translations (default: English)
    let targetLanguage: LanguageCode = .english

    init() {
        self.appleProvider = AppleTranslationProvider()
    }

    /// Register an additional provider (for future providers like IndicTrans2)
    func register(_ provider: TranslationProvider) {
        additionalProviders.removeAll { $0.identifier == provider.identifier }
        additionalProviders.append(provider)
    }

    /// Find the best provider for a language pair
    func findProvider(from source: LanguageCode, to target: LanguageCode) -> TranslationProvider? {
        // Check Apple provider first
        if appleProvider.canTranslate(from: source, to: target) {
            return appleProvider
        }

        // Check additional providers
        return additionalProviders.first { $0.canTranslate(from: source, to: target) }
    }

    /// Check if translation is available for a language
    func canTranslate(from source: LanguageCode) -> Bool {
        findProvider(from: source, to: targetLanguage) != nil
    }

    /// Translate multiple articles from the same source language
    func translateArticles(_ articles: [Article], from source: LanguageCode) async throws -> [Article] {
        guard source != targetLanguage else {
            return articles
        }

        guard canTranslate(from: source) else {
            return articles
        }

        // Collect all texts to translate (title + description for each article)
        var allTexts: [String] = []
        for article in articles {
            allTexts.append(article.title)
            allTexts.append(article.description)
        }

        // Get the appropriate provider
        guard let provider = findProvider(from: source, to: targetLanguage) else {
            return articles
        }

        // Batch translate all texts at once
        let translatedTexts = try await provider.translateBatch(allTexts, from: source, to: targetLanguage)

        // Reconstruct articles with translated content
        var translatedArticles: [Article] = []
        for (index, article) in articles.enumerated() {
            let titleIndex = index * 2
            let descIndex = titleIndex + 1

            let translatedArticle = Article(
                id: article.id,
                title: translatedTexts[titleIndex],
                description: translatedTexts[descIndex],
                link: article.link,
                publishedDate: article.publishedDate,
                source: article.source,
                imageURL: article.imageURL,
                originalTitle: article.originalTitle ?? article.title,
                originalDescription: article.originalDescription ?? article.description,
                language: source,
                isTranslated: true
            )
            translatedArticles.append(translatedArticle)
        }

        return translatedArticles
    }

    /// Get all supported source languages across all providers
    func supportedSourceLanguages() -> Set<LanguageCode> {
        var languages = appleProvider.supportedSourceLanguages
        for provider in additionalProviders {
            languages.formUnion(provider.supportedSourceLanguages)
        }
        return languages
    }
}

// MARK: - Fallback Translation Service (iOS 17 and earlier)
/// A no-op translation service for iOS versions that don't support programmatic translation
final class TranslationServiceUnavailable: TranslationServiceProtocol {
    static let shared = TranslationServiceUnavailable()

    let targetLanguage: LanguageCode = .english

    func canTranslate(from source: LanguageCode) -> Bool {
        false
    }

    func translateArticles(_ articles: [Article], from source: LanguageCode) async throws -> [Article] {
        // Return articles as-is without translation
        articles
    }
}
