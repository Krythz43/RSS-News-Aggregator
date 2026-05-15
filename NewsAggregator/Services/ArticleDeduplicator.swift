//
//  ArticleDeduplicator.swift
//  NewsAggregator
//

import Foundation

/// Clusters articles that cover the same story across sources, returning one
/// representative per cluster (the freshest) annotated with the names of the
/// other sources that ran the same story.
enum ArticleDeduplicator {

    // Overlap-coefficient threshold (intersection / min set size). Tuned to
    // merge re-worded variants of the same headline without merging unrelated
    // stories that happen to share a couple of common nouns.
    private static let similarityThreshold = 0.6
    private static let minSharedTokens = 3
    private static let minTokensForComparison = 3

    private static let stopwords: Set<String> = [
        "the", "and", "for", "with", "from", "that", "this", "these", "those",
        "are", "was", "were", "been", "being", "has", "have", "had", "will",
        "would", "could", "should", "may", "might", "can", "its", "their",
        "his", "her", "our", "your", "not", "but", "than", "then", "into",
        "out", "over", "under", "after", "before", "about", "when", "where",
        "how", "why", "what", "who", "which", "while", "also", "new", "says",
        "said", "amid", "amidst", "ahead", "via"
    ]

    static func deduplicate(_ articles: [Article]) -> [Article] {
        // Newest-first so the freshest article becomes each cluster's primary.
        let sorted = articles.sorted { $0.publishedDate > $1.publishedDate }

        var clusterTokens: [Set<String>] = []
        var clusterPrimary: [Article] = []
        var clusterRelated: [[String]] = []

        for article in sorted {
            let tokens = tokenize(article.title)

            var bestIndex: Int?
            var bestScore = 0.0

            if tokens.count >= minTokensForComparison {
                for i in clusterTokens.indices {
                    let other = clusterTokens[i]
                    guard other.count >= minTokensForComparison else { continue }
                    let score = overlap(tokens, other)
                    if score > bestScore {
                        bestScore = score
                        bestIndex = i
                    }
                }
            }

            if bestScore >= similarityThreshold, let i = bestIndex {
                let primarySource = clusterPrimary[i].source
                if article.source != primarySource && !clusterRelated[i].contains(article.source) {
                    clusterRelated[i].append(article.source)
                }
            } else {
                clusterTokens.append(tokens)
                clusterPrimary.append(article)
                clusterRelated.append([])
            }
        }

        return zip(clusterPrimary, clusterRelated).map { primary, related in
            related.isEmpty ? primary : primary.withRelatedSources(related)
        }
    }

    private static func tokenize(_ string: String) -> Set<String> {
        let lowered = string.lowercased()
        let scalars = lowered.unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) ? Character(scalar) : " "
        }
        return Set(
            String(scalars)
                .split(separator: " ")
                .map(String.init)
                .filter { $0.count >= 3 && !stopwords.contains($0) }
        )
    }

    private static func overlap(_ a: Set<String>, _ b: Set<String>) -> Double {
        let shared = a.intersection(b).count
        guard shared >= minSharedTokens else { return 0 }
        return Double(shared) / Double(min(a.count, b.count))
    }
}
