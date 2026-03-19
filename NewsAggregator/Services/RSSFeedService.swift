//
//  RSSFeedService.swift
//  NewsAggregator
//

import Foundation

actor RSSFeedService {
    enum FeedError: Error, LocalizedError {
        case invalidURL
        case networkError(String, Error)
        case parseError(String)
        case timeout(String)

        var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "Invalid URL"
            case .networkError(let source, let error):
                return "\(source): \(error.localizedDescription)"
            case .parseError(let source):
                return "\(source): Failed to parse feed"
            case .timeout(let source):
                return "\(source): Request timed out"
            }
        }
    }

    struct FetchResult {
        let articles: [Article]
        let errors: [FeedError]
    }

    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        self.session = URLSession(configuration: config)
    }

    func fetchAllFeeds() async -> FetchResult {
        let sources = NewsSource.allSources

        return await withTaskGroup(of: (articles: [Article], error: FeedError?).self) { group in
            for source in sources {
                group.addTask {
                    await self.fetchFeed(from: source)
                }
            }

            var allArticles: [Article] = []
            var allErrors: [FeedError] = []

            for await result in group {
                allArticles.append(contentsOf: result.articles)
                if let error = result.error {
                    allErrors.append(error)
                }
            }

            // Sort by date, newest first
            allArticles.sort { $0.publishedDate > $1.publishedDate }

            return FetchResult(articles: allArticles, errors: allErrors)
        }
    }

    private func fetchFeed(from source: NewsSource) async -> (articles: [Article], error: FeedError?) {
        do {
            var request = URLRequest(url: source.url)
            request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
            request.setValue("text/xml, application/rss+xml, application/atom+xml", forHTTPHeaderField: "Accept")

            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                return ([], .networkError(source.name, NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])))
            }

            let parser = RSSParser(sourceName: source.name, sourceLanguage: source.language)
            let articles = parser.parse(data: data)

            if articles.isEmpty {
                return ([], .parseError(source.name))
            }

            return (articles, nil)
        } catch let error as URLError where error.code == .timedOut {
            return ([], .timeout(source.name))
        } catch {
            return ([], .networkError(source.name, error))
        }
    }
}
