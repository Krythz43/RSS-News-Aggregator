//
//  RSSParser.swift
//  NewsAggregator
//

import Foundation

final class RSSParser: NSObject, XMLParserDelegate {
    private var articles: [Article] = []
    private var currentElement = ""
    private var currentTitle = ""
    private var currentDescription = ""
    private var currentLink = ""
    private var currentPubDate = ""
    private var currentImageURL = ""
    private var isInsideItem = false
    private let sourceName: String
    private let sourceLanguage: LanguageCode

    // Date formatters for various RSS date formats
    private static let dateFormatters: [DateFormatter] = {
        let formats = [
            "EEE, dd MMM yyyy HH:mm:ss Z",      // RFC 822 (standard RSS)
            "EEE, dd MMM yyyy HH:mm:ss zzz",    // RFC 822 variant
            "yyyy-MM-dd'T'HH:mm:ssZ",           // ISO 8601
            "yyyy-MM-dd'T'HH:mm:ss.SSSZ",       // ISO 8601 with milliseconds
            "yyyy-MM-dd'T'HH:mm:ssXXXXX",       // ISO 8601 with timezone
            "yyyy-MM-dd HH:mm:ss",              // Simple format
            "dd MMM yyyy HH:mm:ss Z"            // Variant without day name
        ]
        return formats.map { format in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = format
            return formatter
        }
    }()

    private static let iso8601Formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    init(sourceName: String, sourceLanguage: LanguageCode = .english) {
        self.sourceName = sourceName
        self.sourceLanguage = sourceLanguage
        super.init()
    }

    func parse(data: Data) -> [Article] {
        articles = []
        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.parse()
        return articles
    }

    // MARK: - XMLParserDelegate

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        currentElement = elementName

        // Handle both RSS 2.0 <item> and Atom <entry>
        if elementName == "item" || elementName == "entry" {
            isInsideItem = true
            currentTitle = ""
            currentDescription = ""
            currentLink = ""
            currentPubDate = ""
            currentImageURL = ""
        }

        // Handle Atom link element (has href attribute)
        if isInsideItem && elementName == "link" {
            if let href = attributeDict["href"] {
                currentLink = href
            }
        }

        // Handle media:content or enclosure for images
        if isInsideItem {
            if elementName == "media:content" || elementName == "enclosure" {
                if let url = attributeDict["url"],
                   let type = attributeDict["type"],
                   type.hasPrefix("image/") {
                    currentImageURL = url
                }
            }
            if elementName == "media:thumbnail" {
                if let url = attributeDict["url"] {
                    currentImageURL = url
                }
            }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard isInsideItem else { return }

        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        switch currentElement {
        case "title":
            currentTitle += trimmed
        case "description", "summary", "content":
            currentDescription += trimmed
        case "link":
            currentLink += trimmed
        case "pubDate", "published", "updated", "dc:date":
            currentPubDate += trimmed
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "item" || elementName == "entry" {
            isInsideItem = false

            // Validate required fields
            guard !currentTitle.isEmpty,
                  let linkURL = URL(string: currentLink.trimmingCharacters(in: .whitespaces)) else {
                return
            }

            let cleanDescription = stripHTML(from: currentDescription)
            let publishedDate = parseDate(from: currentPubDate) ?? Date()
            let imageURL = currentImageURL.isEmpty ? nil : URL(string: currentImageURL)

            let article = Article(
                title: currentTitle.trimmingCharacters(in: .whitespacesAndNewlines),
                description: cleanDescription,
                link: linkURL,
                publishedDate: publishedDate,
                source: sourceName,
                imageURL: imageURL,
                language: sourceLanguage
            )
            articles.append(article)
        }
    }

    // MARK: - Helpers

    private func stripHTML(from string: String) -> String {
        // Remove CDATA wrapper if present
        var cleaned = string
            .replacingOccurrences(of: "<![CDATA[", with: "")
            .replacingOccurrences(of: "]]>", with: "")

        // Remove HTML tags
        if let regex = try? NSRegularExpression(pattern: "<[^>]+>", options: .caseInsensitive) {
            let range = NSRange(location: 0, length: cleaned.utf16.count)
            cleaned = regex.stringByReplacingMatches(in: cleaned, options: [], range: range, withTemplate: "")
        }

        // Decode HTML entities
        cleaned = cleaned
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&apos;", with: "'")

        // Collapse multiple whitespace
        if let regex = try? NSRegularExpression(pattern: "\\s+", options: []) {
            let range = NSRange(location: 0, length: cleaned.utf16.count)
            cleaned = regex.stringByReplacingMatches(in: cleaned, options: [], range: range, withTemplate: " ")
        }

        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func parseDate(from string: String) -> Date? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Try ISO8601 formatter first
        if let date = Self.iso8601Formatter.date(from: trimmed) {
            return date
        }

        // Try each date formatter
        for formatter in Self.dateFormatters {
            if let date = formatter.date(from: trimmed) {
                return date
            }
        }

        return nil
    }
}
