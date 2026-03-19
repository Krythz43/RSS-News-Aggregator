//
//  TranslationProvider.swift
//  NewsAggregator
//

import Foundation

/// Represents a language code following ISO 639-1 standard
enum LanguageCode: String, CaseIterable, Hashable {
    case english = "en"
    case hindi = "hi"
    case tamil = "ta"
    case telugu = "te"
    case kannada = "kn"
    case malayalam = "ml"
    case bengali = "bn"
    case marathi = "mr"
    case gujarati = "gu"
    case punjabi = "pa"

    var displayName: String {
        switch self {
        case .english: return "English"
        case .hindi: return "Hindi"
        case .tamil: return "Tamil"
        case .telugu: return "Telugu"
        case .kannada: return "Kannada"
        case .malayalam: return "Malayalam"
        case .bengali: return "Bengali"
        case .marathi: return "Marathi"
        case .gujarati: return "Gujarati"
        case .punjabi: return "Punjabi"
        }
    }
}

/// Errors that can occur during translation
enum TranslationError: Error, LocalizedError {
    case unsupportedLanguagePair(from: LanguageCode, to: LanguageCode)
    case translationFailed(underlying: Error)
    case serviceUnavailable
    case emptyText
    case providerNotFound(for: LanguageCode)

    var errorDescription: String? {
        switch self {
        case .unsupportedLanguagePair(let from, let to):
            return "Translation from \(from.displayName) to \(to.displayName) is not supported"
        case .translationFailed(let error):
            return "Translation failed: \(error.localizedDescription)"
        case .serviceUnavailable:
            return "Translation service is unavailable"
        case .emptyText:
            return "Cannot translate empty text"
        case .providerNotFound(let language):
            return "No translation provider found for \(language.displayName)"
        }
    }
}

/// Protocol defining the interface for translation providers
/// Conform to this protocol to add new translation engines (e.g., Google Translate, IndicTrans2)
protocol TranslationProvider {
    /// Unique identifier for this provider
    var identifier: String { get }

    /// Human-readable name of the provider
    var displayName: String { get }

    /// Set of source languages this provider can translate FROM
    var supportedSourceLanguages: Set<LanguageCode> { get }

    /// Set of target languages this provider can translate TO
    var supportedTargetLanguages: Set<LanguageCode> { get }

    /// Check if this provider can handle the given language pair
    func canTranslate(from source: LanguageCode, to target: LanguageCode) -> Bool

    /// Translate text from source language to target language
    /// - Parameters:
    ///   - text: The text to translate
    ///   - source: The source language
    ///   - target: The target language
    /// - Returns: The translated text
    func translate(_ text: String, from source: LanguageCode, to target: LanguageCode) async throws -> String

    /// Batch translate multiple texts (default implementation provided)
    func translateBatch(_ texts: [String], from source: LanguageCode, to target: LanguageCode) async throws -> [String]
}

// MARK: - Default Implementation
extension TranslationProvider {
    func canTranslate(from source: LanguageCode, to target: LanguageCode) -> Bool {
        supportedSourceLanguages.contains(source) && supportedTargetLanguages.contains(target)
    }

    /// Default batch implementation - translates sequentially
    /// Providers can override for more efficient batch processing
    func translateBatch(_ texts: [String], from source: LanguageCode, to target: LanguageCode) async throws -> [String] {
        var results: [String] = []
        for text in texts {
            let translated = try await translate(text, from: source, to: target)
            results.append(translated)
        }
        return results
    }
}
