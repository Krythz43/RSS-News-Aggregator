//
//  AppleTranslationProvider.swift
//  NewsAggregator
//

import Foundation
import SwiftUI
import Translation
import Combine

// MARK: - Translation Configuration
/// Configuration for a translation request
struct TranslationConfiguration: Equatable {
    let sourceLanguage: LanguageCode
    let targetLanguage: LanguageCode

    @available(iOS 18.0, macOS 15.0, *)
    var sourceLocale: Locale.Language {
        Locale.Language(identifier: sourceLanguage.rawValue)
    }

    @available(iOS 18.0, macOS 15.0, *)
    var targetLocale: Locale.Language {
        Locale.Language(identifier: targetLanguage.rawValue)
    }
}

// MARK: - Translation Batch
/// A batch of texts to be translated
struct TranslationBatch: Equatable {
    let id: UUID
    let texts: [String]
    let configuration: TranslationConfiguration

    init(texts: [String], from source: LanguageCode, to target: LanguageCode) {
        self.id = UUID()
        self.texts = texts
        self.configuration = TranslationConfiguration(sourceLanguage: source, targetLanguage: target)
    }
}

// MARK: - Apple Translation Provider (iOS 18.0+)
/// Translation provider using Apple's built-in Translation framework
/// Requires iOS 18.0+ for programmatic translation via TranslationSession
/// iOS 17.4 only supports translationPresentation (UI popup) which isn't suitable for automatic translation
@available(iOS 18.0, macOS 15.0, *)
@MainActor
final class AppleTranslationProvider: ObservableObject, TranslationProvider {
    nonisolated let identifier = "apple.translation"
    nonisolated let displayName = "Apple Translate"

    // Apple Translation currently supports Hindi among Indian languages
    nonisolated let supportedSourceLanguages: Set<LanguageCode> = [.hindi]
    nonisolated let supportedTargetLanguages: Set<LanguageCode> = [.english]

    // Published state for SwiftUI binding
    @Published var currentBatch: TranslationBatch?

    // Continuation for async/await bridge
    private var translationContinuation: CheckedContinuation<[String], Error>?

    nonisolated func canTranslate(from source: LanguageCode, to target: LanguageCode) -> Bool {
        supportedSourceLanguages.contains(source) && supportedTargetLanguages.contains(target)
    }

    func translate(_ text: String, from source: LanguageCode, to target: LanguageCode) async throws -> String {
        let results = try await translateBatch([text], from: source, to: target)
        guard let result = results.first else {
            throw TranslationError.translationFailed(underlying: NSError(
                domain: "AppleTranslation",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "No translation result"]
            ))
        }
        return result
    }

    func translateBatch(_ texts: [String], from source: LanguageCode, to target: LanguageCode) async throws -> [String] {
        guard !texts.isEmpty else { return [] }

        guard canTranslate(from: source, to: target) else {
            throw TranslationError.unsupportedLanguagePair(from: source, to: target)
        }

        // Check availability first
        let availability = LanguageAvailability()
        let sourceLocale = Locale.Language(identifier: source.rawValue)
        let targetLocale = Locale.Language(identifier: target.rawValue)
        let status = await availability.status(from: sourceLocale, to: targetLocale)

        switch status {
        case .installed, .supported:
            break
        case .unsupported:
            throw TranslationError.unsupportedLanguagePair(from: source, to: target)
        @unknown default:
            throw TranslationError.serviceUnavailable
        }

        // Create batch and wait for translation via SwiftUI
        return try await withCheckedThrowingContinuation { continuation in
            self.translationContinuation = continuation
            self.currentBatch = TranslationBatch(texts: texts, from: source, to: target)
        }
    }

    /// Called by the SwiftUI translation handler when translation completes
    func completeTranslation(with results: [String]) {
        translationContinuation?.resume(returning: results)
        translationContinuation = nil
        currentBatch = nil
    }

    /// Called by the SwiftUI translation handler when translation fails
    func failTranslation(with error: Error) {
        translationContinuation?.resume(throwing: error)
        translationContinuation = nil
        currentBatch = nil
    }
}

// MARK: - SwiftUI Translation Handler View Modifier
/// A view modifier that handles translation requests from AppleTranslationProvider
@available(iOS 18.0, macOS 15.0, *)
struct TranslationHandler: ViewModifier {
    @ObservedObject var provider: AppleTranslationProvider

    func body(content: Content) -> some View {
        content
            .translationTask(
                source: provider.currentBatch?.configuration.sourceLocale,
                target: provider.currentBatch?.configuration.targetLocale,
                action: handleTranslation
            )
    }

    @Sendable
    private func handleTranslation(session: TranslationSession?) async {
        guard let batch = provider.currentBatch,
              let session = session else {
            return
        }

        do {
            // Create translation requests
            let requests = batch.texts.enumerated().map { index, text in
                TranslationSession.Request(sourceText: text, clientIdentifier: "\(index)")
            }

            // Perform batch translation
            let responses = try await session.translations(from: requests)

            // Sort by client identifier to maintain order
            let sortedResponses = responses.sorted {
                (Int($0.clientIdentifier ?? "0") ?? 0) < (Int($1.clientIdentifier ?? "0") ?? 0)
            }

            let translatedTexts = sortedResponses.map { $0.targetText }

            await MainActor.run {
                provider.completeTranslation(with: translatedTexts)
            }
        } catch {
            await MainActor.run {
                provider.failTranslation(with: TranslationError.translationFailed(underlying: error))
            }
        }
    }
}

@available(iOS 18.0, macOS 15.0, *)
extension View {
    /// Attaches the Apple translation handler to this view
    func translationHandler(provider: AppleTranslationProvider) -> some View {
        modifier(TranslationHandler(provider: provider))
    }
}

// MARK: - Fallback for older OS versions
/// Stub provider for older OS versions that don't support Apple Translation
struct AppleTranslationProviderUnavailable: TranslationProvider {
    let identifier = "apple.translation.unavailable"
    let displayName = "Apple Translate (Unavailable)"
    let supportedSourceLanguages: Set<LanguageCode> = []
    let supportedTargetLanguages: Set<LanguageCode> = []

    func translate(_ text: String, from source: LanguageCode, to target: LanguageCode) async throws -> String {
        throw TranslationError.serviceUnavailable
    }
}
