//
//  ArticleRowView.swift
//  NewsAggregator
//

import SwiftUI

struct ArticleRowView: View {
    let article: Article

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Source and date line
            HStack(spacing: 8) {
                Text(article.source.uppercased())
                    .font(.custom("Georgia", size: 10))
                    .tracking(1.5)
                    .foregroundStyle(.black.opacity(0.5))

                Text("•")
                    .foregroundStyle(.black.opacity(0.3))

                Text(article.relativeDate)
                    .font(.custom("Georgia", size: 10))
                    .italic()
                    .foregroundStyle(.black.opacity(0.5))

                // Translation indicator
                if article.isTranslated {
                    Text("•")
                        .foregroundStyle(.black.opacity(0.3))

                    HStack(spacing: 2) {
                        Image(systemName: "character.bubble")
                            .font(.system(size: 8))
                        Text("Translated")
                            .font(.custom("Georgia", size: 9))
                            .italic()
                    }
                    .foregroundStyle(.black.opacity(0.4))
                }

                Spacer()
            }

            // Headline
            Text(article.title)
                .font(.custom("Georgia", size: 18))
                .fontWeight(.semibold)
                .foregroundStyle(.black)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)

            // Description
            if !article.description.isEmpty {
                Text(article.description)
                    .font(.custom("Georgia", size: 14))
                    .foregroundStyle(.black.opacity(0.7))
                    .lineLimit(3)
                    .lineSpacing(2)
            }

            // Also covered by other sources
            if !article.relatedSources.isEmpty {
                Text("Also: \(article.relatedSources.joined(separator: ", "))".uppercased())
                    .font(.custom("Georgia", size: 9))
                    .tracking(1.2)
                    .foregroundStyle(.black.opacity(0.45))
                    .lineLimit(2)
                    .padding(.top, 2)
            }

            // Thin divider
            Rectangle()
                .fill(.black.opacity(0.15))
                .frame(height: 1)
                .padding(.top, 12)
        }
        .padding(.vertical, 12)
    }
}

#Preview {
    ArticleRowView(article: Article(
        title: "Sample Headline for Testing the Layout of This News Application",
        description: "This is a sample description that shows how the article preview will look in the list view. It should be limited to three lines maximum.",
        link: URL(string: "https://example.com")!,
        publishedDate: Date().addingTimeInterval(-3600),
        source: "Sample Source"
    ))
    .padding()
    .background(Color(red: 0.96, green: 0.96, blue: 0.94))
}
