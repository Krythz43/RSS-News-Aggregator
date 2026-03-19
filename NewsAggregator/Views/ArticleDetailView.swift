//
//  ArticleDetailView.swift
//  NewsAggregator
//

import SwiftUI
import SafariServices

struct ArticleDetailView: View {
    let article: Article
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SafariView(url: article.link)
                .ignoresSafeArea()
                .navigationTitle(article.source)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Done") {
                            dismiss()
                        }
                        .font(.custom("Georgia", size: 16))
                    }

                    ToolbarItem(placement: .topBarTrailing) {
                        ShareLink(item: article.link) {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }
        }
    }
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let config = SFSafariViewController.Configuration()
        config.entersReaderIfAvailable = true
        config.barCollapsingEnabled = true

        let safari = SFSafariViewController(url: url, configuration: config)
        safari.preferredControlTintColor = .black
        return safari
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

#Preview {
    ArticleDetailView(article: Article(
        title: "Sample Article",
        description: "Sample description",
        link: URL(string: "https://apple.com")!,
        publishedDate: Date(),
        source: "Apple"
    ))
}
